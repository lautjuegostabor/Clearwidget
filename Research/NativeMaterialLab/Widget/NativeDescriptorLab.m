#import "NativeDescriptorLab.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <os/log.h>
#import <dispatch/dispatch.h>
#import <string.h>
#import <stdlib.h>

// Scope: only named Clear/Blur variants in this lab extension.
// No IPC, no changes to other widgets, no access to the renderer process.
NSInteger CWLabStyleForKind(NSString *kind) {
    if ([kind isEqualToString:@"CWLabClear"] ||
        [kind isEqualToString:@"CWLabClearTint08"] ||
        [kind isEqualToString:@"CWLabClearTint16"] ||
        [kind isEqualToString:@"CWLabLightBlur50"] ||
        [kind isEqualToString:@"CWLabLightBlur85"]) return 1;
    if ([kind isEqualToString:@"CWLabBlur"]) return 2;
    return 0;
}
BOOL CWLabUsesExactStyleForKind(NSString *kind) {
    return [kind isEqualToString:@"CWLabExactGlass"];
}
static BOOL CWMethod(Method method, char result, unsigned n) {
    if (!method || method_getNumberOfArguments(method) != n) return NO;
    char *type = method_copyReturnType(method);
    BOOL matches = type && type[0] == result;
    free(type);
    return matches;
}
static char CWArg(id object, SEL sel) {
    Method method=class_getInstanceMethod(object_getClass(object),sel);
    if (!CWMethod(method,'v',3)) return 0;
    char *type=method_copyArgumentType(method,2);
    char c=type && type[0] && !type[1] ? type[0] : 0;
    free(type);
    return c;
}
static BOOL CWSetBool(id obj, SEL sel, BOOL value) {
    switch(CWArg(obj,sel)) {
        case 'B': ((void(*)(id,SEL,_Bool))objc_msgSend)(obj,sel,value != 0); return YES;
        case 'c': ((void(*)(id,SEL,signed char))objc_msgSend)(obj,sel,value != 0); return YES;
        default: return NO;
    }
}
static BOOL CWSetStyle(id obj, NSInteger value) {
    SEL s=NSSelectorFromString(@"setPreferredBackgroundStyle:");
    switch(CWArg(obj,s)) {
        case 'q': ((void(*)(id,SEL,long long))objc_msgSend)(obj,s,value); return YES;
        case 'Q': ((void(*)(id,SEL,unsigned long long))objc_msgSend)(obj,s,value); return YES;
        case 'i': ((void(*)(id,SEL,int))objc_msgSend)(obj,s,(int)value); return YES;
        case 'I': ((void(*)(id,SEL,unsigned int))objc_msgSend)(obj,s,(unsigned int)value); return YES;
        default: return NO;
    }
}
static NSInteger CWStyle(id descriptor) {
    Class desc=NSClassFromString(@"CHSWidgetDescriptor");
    Class control=NSClassFromString(@"CHSControlDescriptor");
    if (!desc || ![descriptor isKindOfClass:desc] || (control && [descriptor isKindOfClass:control])) return 0;
    SEL kind=NSSelectorFromString(@"kind");
    if (!CWMethod(class_getInstanceMethod(object_getClass(descriptor),kind),'@',2)) return 0;
    id name=((id(*)(id,SEL))objc_msgSend)(descriptor,kind);
    return [name isKindOfClass:NSString.class] ? CWLabStyleForKind(name) : 0;
}
static id CWStyledDescriptor(id descriptor, NSInteger style) {
    if (![descriptor respondsToSelector:@selector(mutableCopyWithZone:)]) return nil;
    id copy=[descriptor mutableCopy];
    if (!copy || copy == descriptor || ![copy isKindOfClass:NSClassFromString(@"CHSWidgetDescriptor")]) return nil;
    if (!CWSetBool(copy,NSSelectorFromString(@"setBackgroundRemovable:"),YES) ||
        !CWSetBool(copy,NSSelectorFromString(@"setTransparent:"),YES)) return nil;
    if (style==2 && !CWSetBool(copy,NSSelectorFromString(@"setSupportsVibrantContent:"),YES)) return nil;
    if (!CWSetStyle(copy,style)) return nil;
    NSNumber *value=[copy valueForKey:@"preferredBackgroundStyle"];
    if (![value isKindOfClass:NSNumber.class] || value.integerValue!=style) return nil;
    // Let the secure coder serialize the mutable descriptor, rather than
    // assuming that copy will preserve the new private attributes.
    return copy;
}

// Local metadata-only trace of the actual descriptor result. No host mutation.
static NSString * const CWTraceKey=@"CWLabArchiveTrace.v1";
static BOOL CWOpticalKey(NSString *key) {
    NSString *s=key.lowercaseString;
    for (NSString *t in @[@"glass",@"tint",@"render",@"display",@"scheme",@"appearance",
        @"background",@"subdued",@"whitepoint",@"white_point",@"contrast",@"vibran",
        @"transparent",@"filterstyle",@"material",@"specular",@"shadow"]) {
        if ([s containsString:t]) return YES;
    }
    return NO;
}
@interface CWTraceArchiver : NSKeyedArchiver
@property(nonatomic,strong) NSMutableOrderedSet<NSString *> *optical;
@property(nonatomic,strong) NSMutableOrderedSet<NSString *> *other;
@property(nonatomic) BOOL sawExact;
- (void)record:(NSString *)line priority:(BOOL)priority;
- (void)noteExact:(id)object;
- (NSString *)reportWithStatus:(NSString *)status;
@end
@implementation CWTraceArchiver
- (void)record:(NSString *)line priority:(BOOL)priority {
    if (!self.optical) self.optical=[NSMutableOrderedSet orderedSet];
    if (!self.other) self.other=[NSMutableOrderedSet orderedSet];
    NSMutableOrderedSet *target=priority?self.optical:self.other;
    if(target.count<256 && line.length<=500) [target addObject:line];
}
- (void)noteExact:(id)object {
    self.sawExact=YES;
    [self record:[@"Exact descriptor class: " stringByAppendingString:NSStringFromClass(object_getClass(object))] priority:YES];
    for(Class c=object_getClass(object);c && c!=NSObject.class;c=class_getSuperclass(c)){
        unsigned n=0; Ivar *ivars=class_copyIvarList(c,&n);
        for(unsigned i=0;i<n;i++){
            const char *name=ivar_getName(ivars[i]),*type=ivar_getTypeEncoding(ivars[i]);
            NSString *key=name ? @(name) : @"?";
            [self record:[NSString stringWithFormat:@"ivar %@.%@ : %s",NSStringFromClass(c),key,type?:"?"] priority:CWOpticalKey(key)];
        }
        free(ivars);
    }
}
- (void)encodeObject:(id)object forKey:(NSString *)key {
    NSString *cls=object?NSStringFromClass(object_getClass(object)):@"nil";
    [self record:[NSString stringWithFormat:@"object %@ : %@",key,cls] priority:CWOpticalKey(key)||CWOpticalKey(cls)];
    [super encodeObject:object forKey:key];
}
- (void)encodeConditionalObject:(id)object forKey:(NSString *)key {
    NSString *cls=object?NSStringFromClass(object_getClass(object)):@"nil";
    [self record:[NSString stringWithFormat:@"conditional %@ : %@",key,cls] priority:CWOpticalKey(key)||CWOpticalKey(cls)];
    [super encodeConditionalObject:object forKey:key];
}
- (void)scalar:(NSString *)key type:(NSString *)type value:(NSString *)value {
    BOOL optical=CWOpticalKey(key);
    [self record:optical?[NSString stringWithFormat:@"%@ %@ = %@",type,key,value]:[NSString stringWithFormat:@"%@ %@",type,key] priority:optical];
}
- (void)encodeBool:(BOOL)v forKey:(NSString *)k {[self scalar:k type:@"bool" value:v?@"1":@"0"];[super encodeBool:v forKey:k];}
- (void)encodeInteger:(NSInteger)v forKey:(NSString *)k {[self scalar:k type:@"integer" value:@(v).stringValue];[super encodeInteger:v forKey:k];}
- (void)encodeInt:(int)v forKey:(NSString *)k {[self scalar:k type:@"int" value:@(v).stringValue];[super encodeInt:v forKey:k];}
- (void)encodeInt32:(int32_t)v forKey:(NSString *)k {[self scalar:k type:@"int32" value:@(v).stringValue];[super encodeInt32:v forKey:k];}
- (void)encodeInt64:(int64_t)v forKey:(NSString *)k {[self scalar:k type:@"int64" value:@(v).stringValue];[super encodeInt64:v forKey:k];}
- (void)encodeFloat:(float)v forKey:(NSString *)k {[self scalar:k type:@"float" value:@(v).stringValue];[super encodeFloat:v forKey:k];}
- (void)encodeDouble:(double)v forKey:(NSString *)k {[self scalar:k type:@"double" value:@(v).stringValue];[super encodeDouble:v forKey:k];}
- (NSString *)reportWithStatus:(NSString *)status {
    NSMutableString *out=[NSMutableString stringWithFormat:@"NativeMaterialLab 0.1.8\nLocal archive of real DescriptorFetchResult; not proof of host acceptance.\nOS: %@\nStatus: %@\nExact encoder observed: %@\n",NSProcessInfo.processInfo.operatingSystemVersionString,status,self.sawExact?@"YES":@"NO"];
    BOOL truncated=NO;
    for(NSArray<NSString *> *group in @[self.optical.array?:@[],self.other.array?:@[]]){
        for(NSString *line in group){
            if([out lengthOfBytesUsingEncoding:NSUTF8StringEncoding]+[line lengthOfBytesUsingEncoding:NSUTF8StringEncoding]+24>4100){truncated=YES;continue;}
            [out appendFormat:@"%@\n",line];
        }
    }
    if(truncated)[out appendString:@"[trace truncated]\n"];
    return out;
}
@end
static void CWPublishTrace(CWTraceArchiver *coder,NSString *status){
    @try {
        NSString *report=[coder reportWithStatus:status];
        NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
        // Prefer a trace of the exact descriptor over later unrelated requests.
        NSString *old=[d stringForKey:CWTraceKey];
        if(!coder.sawExact && [old containsString:@"Exact encoder observed: YES"]) return;
        if(![old isEqualToString:report]) [d setObject:report forKey:CWTraceKey];
        os_log_info(OS_LOG_DEFAULT,"CWLab archive trace: %{public}@",report);
    } @catch(NSException *e){os_log_error(OS_LOG_DEFAULT,"CWLab trace save failed: %{public}@",e.name);}
}
NSString *CWLabTraceReport(void){
    return [NSUserDefaults.standardUserDefaults stringForKey:CWTraceKey]?:@"No descriptor trace received yet.";
}
#if defined(CW_LAB_TEST)
NSString *CWLabTestTrace(void){
    CWTraceArchiver *a=[[CWTraceArchiver alloc] initRequiringSecureCoding:YES];
    [a encodeObject:@[@"private-test-value"] forKey:@"glassOptions"];
    [a encodeInteger:3 forKey:@"filterStyle"];
    [a encodeBool:YES forKey:@"wantsSubduedGlass"];
    [a encodeObject:@"private-test-value" forKey:@"unrelated"];
    [a finishEncoding];
    return [a reportWithStatus:@"mock only"];
}
#endif
@interface CWLabCoder : CWTraceArchiver
@property(nonatomic) BOOL encountered;
@property(nonatomic) BOOL failed;
@property(nonatomic) NSUInteger replacements;
@end
@implementation CWLabCoder
- (void)encodeObject:(id)object forKey:(NSString *)key {
    if (!self.encountered && [key isEqualToString:@"widgetDescriptors"] && [object isKindOfClass:NSArray.class]) {
        self.encountered=YES;
        NSMutableArray *descriptors=[NSMutableArray array];
        for (id descriptor in (NSArray *)object) {
            NSInteger style=CWStyle(descriptor);
            id next=style ? CWStyledDescriptor(descriptor,style) : descriptor;
            if (!next) { self.failed=YES; break; }
            if (style) self.replacements++;
            [descriptors addObject:next];
        }
        [super encodeObject:self.failed ? object : [descriptors copy] forKey:key];
        return;
    }
    [super encodeObject:object forKey:key];
}
@end

static id CWLabPatch(id result) {
    if (!result) return result;
    Class resultClass=object_getClass(result);
    if (![NSStringFromClass(resultClass) hasSuffix:@"DescriptorFetchResult"]) return result;
    CWLabCoder *coder=nil;
    @try {
        if (!CWMethod(class_getInstanceMethod(resultClass,@selector(encodeWithCoder:)),'v',3) ||
            !CWMethod(class_getInstanceMethod(resultClass,@selector(initWithCoder:)),'@',3)) return result;
        coder=[[CWLabCoder alloc] initRequiringSecureCoding:YES];
        [(id<NSCoding>)result encodeWithCoder:coder];
        [coder finishEncoding];
        if (!coder.encountered || coder.failed || !coder.replacements) {
            CWPublishTrace(coder,[NSString stringWithFormat:@"original forwarded; collection=%d failed=%d replacements=%lu",coder.encountered,coder.failed,(unsigned long)coder.replacements]);
            os_log_error(OS_LOG_DEFAULT,"CWLab: descriptor collection not patched (%{public}d/%{public}d)",coder.encountered,coder.failed);
            return result;
        }
        NSError *error=nil;
        NSKeyedUnarchiver *decoder=[[NSKeyedUnarchiver alloc] initForReadingFromData:coder.encodedData error:&error];
        if (!decoder || error) { CWPublishTrace(coder,@"local decoder creation failed; original forwarded"); return result; }
        decoder.requiresSecureCoding=YES;
        id updated=[(id<NSCoding>)[resultClass alloc] initWithCoder:decoder];
        [decoder finishDecoding];
        if (!updated || decoder.error || object_getClass(updated)!=resultClass) {CWPublishTrace(coder,@"local round-trip rejected; original forwarded"); return result;}
        CWPublishTrace(coder,[NSString stringWithFormat:@"local round-trip OK; forwarding candidate result; replacements=%lu",(unsigned long)coder.replacements]);
        os_log_info(OS_LOG_DEFAULT,"CWLab: returning %lu candidate descriptors; host acceptance unknown",(unsigned long)coder.replacements);
        return updated;
    } @catch (NSException *error) {
        if(coder) CWPublishTrace(coder,[@"exception; original forwarded: " stringByAppendingString:error.name]);
        os_log_error(OS_LOG_DEFAULT,"CWLab: archive rejected: %{public}@",error.name);
        return result;
    }
}
typedef void (^CWCompletion)(id);
typedef void (*CWFetch)(id,SEL,CWCompletion);
static CWFetch allOriginal=NULL, currentOriginal=NULL;
static void CWForward(CWFetch original,id self,SEL sel,CWCompletion completion) {
    if (!original) return;
    if (!completion) { original(self,sel,completion); return; }
    original(self,sel,^(id result){ completion(CWLabPatch(result)); });
}
static void CWAll(id self,SEL sel,CWCompletion cb){ CWForward(allOriginal,self,sel,cb); }
static void CWCurrent(id self,SEL sel,CWCompletion cb){ CWForward(currentOriginal,self,sel,cb); }
static void CWInstall(Class cls,SEL sel,IMP impl,CWFetch *original) {
    if (!cls || *original) return;
    unsigned n=0; Method *methods=class_copyMethodList(cls,&n); Method method=NULL;
    for(unsigned i=0;i<n;i++) if(method_getName(methods[i])==sel){method=methods[i];break;}
    free(methods);
    if (!CWMethod(method,'v',3)) return;
    char *arg=method_copyArgumentType(method,2);
    BOOL block=arg && !strcmp(arg,"@?");
    free(arg);
    if(!block) return;
    IMP previous=method_getImplementation(method);
    if(!previous || previous==impl) return;
    *original=(CWFetch)previous;
    method_setImplementation(method,impl);
}
// FlekDeck's original-descriptor encoding mechanism, scoped to a single
// widget kind in this extension. No descriptor copies or other flag changes.
typedef void (*CWDescriptorEncode)(id, SEL, NSCoder *);
static CWDescriptorEncode exactOriginal=NULL;
static ptrdiff_t exactOffset=0;
static void CWExactEncode(id object, SEL sel, NSCoder *coder) {
    SEL kindSelector=NSSelectorFromString(@"kind");
    if (CWMethod(class_getInstanceMethod(object_getClass(object),kindSelector),'@',2)) {
        id kind=((id(*)(id,SEL))objc_msgSend)(object,kindSelector);
        if ([kind isKindOfClass:NSString.class] && CWLabUsesExactStyleForKind(kind)) {
            NSInteger oldStyle=0, newStyle=2;
            char *storage=(char *)(__bridge void *)object+exactOffset;
            memcpy(&oldStyle,storage,sizeof(oldStyle));
            memcpy(storage,&newStyle,sizeof(newStyle));
            if([coder isKindOfClass:CWTraceArchiver.class]) [(CWTraceArchiver *)coder noteExact:object];
            os_log_info(OS_LOG_DEFAULT,"CWExact: original descriptor %{public}ld -> 2",(long)oldStyle);
        }
    }
    exactOriginal(object,sel,coder);
}
static void CWInstallExact(void) {
    if (exactOriginal) return;
    Class base=NSClassFromString(@"CHSBaseDescriptor");
    Class desc=NSClassFromString(@"CHSWidgetDescriptor");
    if (!base || !desc || ![desc isSubclassOfClass:base]) return;
    Ivar ivar=class_getInstanceVariable(base,"_preferredBackgroundStyle");
    if (!ivar || strcmp(ivar_getTypeEncoding(ivar),"q")) return;
    ptrdiff_t offset=ivar_getOffset(ivar);
    if(offset<0 || (size_t)offset+sizeof(NSInteger)>class_getInstanceSize(base)) return;
    SEL sel=@selector(encodeWithCoder:);
    unsigned n=0; Method *methods=class_copyMethodList(desc,&n); Method method=NULL;
    for(unsigned i=0;i<n;i++) if(method_getName(methods[i])==sel){method=methods[i];break;}
    free(methods);
    if(!CWMethod(method,'v',3)) return;
    char *arg=method_copyArgumentType(method,2);
    BOOL valid=arg && arg[0]=='@'; free(arg);
    if(!valid) return;
    IMP original=method_getImplementation(method);
    if(!original || original==(IMP)CWExactEncode) return;
    exactOffset=offset;
    exactOriginal=(CWDescriptorEncode)original;
    method_setImplementation(method,(IMP)CWExactEncode);
    os_log_info(OS_LOG_DEFAULT,"CWExact: installed original descriptor encoder");
}
static void CWAttempt(void) {
    @synchronized(NSObject.class) {
        CWInstallExact();
        Class cls=NSClassFromString(@"_TtCC9WidgetKit24WidgetExtensionXPCServer14ExportedObject");
        CWInstall(cls,NSSelectorFromString(@"getAllCurrentDescriptorsWithCompletion:"),(IMP)CWAll,&allOriginal);
        CWInstall(cls,NSSelectorFromString(@"getCurrentDescriptorsWithCompletion:"),(IMP)CWCurrent,&currentOriginal);
    }
}
void CWLabInstall(void) {
    CWAttempt();
    static dispatch_once_t once;
    dispatch_once(&once,^{ dispatch_async(dispatch_get_main_queue(),^{ CWAttempt(); }); });
}
#if !defined(CW_LAB_TEST)
__attribute__((constructor)) static void CWLabEarly(void) {
    @autoreleasepool { CWAttempt(); }
}
#endif

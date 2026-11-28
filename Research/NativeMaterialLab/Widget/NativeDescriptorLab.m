#import "NativeDescriptorLab.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <os/log.h>
#import <dispatch/dispatch.h>
#import <string.h>
#import <stdlib.h>
#import <unistd.h>

// Observation inside this extension only. No locally fabricated optical objects,
// no XPC request, no host mutation. Retain the previously tested exact encoder.
BOOL CWLabUsesExactStyleForKind(NSString *kind) {
    return [kind isEqualToString:@"CWLabExactGlass"];
}
static BOOL CWMethod(Method method, char result, unsigned n) {
    if (!method || method_getNumberOfArguments(method) != n) return NO;
    char *type=method_copyReturnType(method);
    BOOL ok=type && type[0]==result;
    free(type); return ok;
}
static NSString *const CWLogKey=@"CWLabPassiveDecode.v2";
static NSString *const CWCountKey=@"CWLabPassiveCounts.v2";
static NSArray<NSString *> *CWNames(void) {
    return @[@"Tint/BSXPC",@"Glass/BSXPC",@"Render/NS",@"Render/BSXPC",
             @"Configured/NS",@"Configured/BSXPC",@"Baseline",@"Render snapshot"];
}
static NSString *CWSession(void) {
    static NSString *session;
    static dispatch_once_t once;
    dispatch_once(&once,^{session=[NSString stringWithFormat:@"%@ pid=%d start=%@",NSProcessInfo.processInfo.processName,getpid(),NSDate.date];});
    return session;
}
static void CWRecord(NSUInteger slot, NSString *detail) {
    @try {
        @synchronized(NSUserDefaults.class) {
            NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
            NSMutableArray *events=[[d arrayForKey:CWLogKey] mutableCopy]?:[NSMutableArray array];
            NSMutableDictionary *counts=[[d dictionaryForKey:CWCountKey] mutableCopy]?:[NSMutableDictionary dictionary];
            NSString *name=CWNames()[slot];
            NSUInteger n=[counts[name] unsignedIntegerValue]+1;
            counts[name]=@(n);
            NSString *line=[NSString stringWithFormat:@"%@ pid=%d %@ #%lu %@",NSDate.date,getpid(),name,(unsigned long)n,detail];
            if(line.length>420) line=[[line substringToIndex:420] stringByAppendingString:@"…"];
            [events addObject:line];
            while(events.count>7) [events removeObjectAtIndex:0];
            [d setObject:events forKey:CWLogKey];
            [d setObject:counts forKey:CWCountKey];
            os_log_info(OS_LOG_DEFAULT,"CWLab passive %{public}@",line);
        }
    } @catch(NSException *e) { os_log_error(OS_LOG_DEFAULT,"CWLab observation save %{public}@",e.name); }
}
static NSString *CWScalar(id obj,NSString *key) {
    if(!obj) return @"nil";
    SEL sel=NSSelectorFromString(key);
    Method m=class_getInstanceMethod(object_getClass(obj),sel);
    if(!m || method_getNumberOfArguments(m)!=2) return @"NA";
    char *type=method_copyReturnType(m);
    char c=type?type[0]:0; free(type);
    switch(c) {
        case 'B': return ((_Bool(*)(id,SEL))objc_msgSend)(obj,sel)?@"1":@"0";
        case 'c': return [NSString stringWithFormat:@"%d",((signed char(*)(id,SEL))objc_msgSend)(obj,sel)];
        case 'q': return [NSString stringWithFormat:@"%lld",((long long(*)(id,SEL))objc_msgSend)(obj,sel)];
        case 'Q': return [NSString stringWithFormat:@"%llu",((unsigned long long(*)(id,SEL))objc_msgSend)(obj,sel)];
        case 'i': return [NSString stringWithFormat:@"%d",((int(*)(id,SEL))objc_msgSend)(obj,sel)];
        case 'I': return [NSString stringWithFormat:@"%u",((unsigned int(*)(id,SEL))objc_msgSend)(obj,sel)];
        case 'd': return [NSString stringWithFormat:@"%.4f",((double(*)(id,SEL))objc_msgSend)(obj,sel)];
        case 'f': return [NSString stringWithFormat:@"%.4f",((float(*)(id,SEL))objc_msgSend)(obj,sel)];
        default: return @"NA";
    }
}
static id CWObject(id obj,NSString *key) {
    if(!obj) return nil;
    SEL sel=NSSelectorFromString(key);
    if(!CWMethod(class_getInstanceMethod(object_getClass(obj),sel),'@',2)) return nil;
    return ((id(*)(id,SEL))objc_msgSend)(obj,sel);
}
static NSString *CWFields(id obj,NSArray<NSString *> *keys) {
    NSMutableArray *fields=[NSMutableArray array];
    for(NSString *k in keys) [fields addObject:[NSString stringWithFormat:@"%@=%@",k,CWScalar(obj,k)]];
    return [fields componentsJoinedByString:@" "];
}
static NSString *CWGlass(id obj) {
    return obj?CWFields(obj,@[@"wantsSubduedGlass",@"wantsWhitePointBoost",@"wantsHighlightsDisplayAngle"]):@"nil/unavailable";
}
static NSString *CWDescribe(id obj,NSUInteger slot) {
    if(!obj) return @"decoder returned nil";
    NSString *name=NSStringFromClass(object_getClass(obj));
    if(slot==0) return [NSString stringWithFormat:@"%@ %@ options={%@}",name,
        CWFields(obj,@[@"filterStyle",@"fraction",@"isClearGlass",@"isAccentedGlass",@"wantsGlassMaterial",@"wantsSubduedGlass",@"effectiveRenderingMode"]),
        CWGlass(CWObject(obj,@"glassOptions"))];
    if(slot==1) return [NSString stringWithFormat:@"%@ %@",name,CWGlass(obj)];
    if(slot==2||slot==3) return [NSString stringWithFormat:@"%@ %@",name,CWFields(obj,@[@"renderingMode",@"backgroundViewPolicy"])];
    id schemes=CWObject(obj,@"supportedRenderSchemes");
    NSMutableArray *summaries=[NSMutableArray array];
    if([schemes isKindOfClass:NSArray.class]||[schemes isKindOfClass:NSSet.class]){
        for(id scheme in schemes){
            if(summaries.count>=3) break;
            [summaries addObject:CWFields(scheme,@[@"renderingMode",@"backgroundViewPolicy"])];
        }
    }
    return [NSString stringWithFormat:@"%@ %@ renderSchemes=%@ {%@}",name,CWFields(obj,@[@"allowsContentPreferredColorSchemes"]),
        schemes?NSStringFromClass(object_getClass(schemes)):@"nil/unavailable",[summaries componentsJoinedByString:@";"]];
}
// ARC ownership explicitly matches Objective-C init-family (+1 result, consumed self).
typedef id (*CWDecoder)(id __attribute__((ns_consumed)),SEL,id) __attribute__((ns_returns_retained));
static CWDecoder originals[6]={NULL};
static void CWObserve(id result,NSUInteger slot) {
    @try { CWRecord(slot,CWDescribe(result,slot)); }
    @catch(NSException *e){CWRecord(slot,[@"read exception " stringByAppendingString:e.name]);}
}
#define CW_DECODE(N) \
static id __attribute__((ns_returns_retained)) CWDecode##N(id __attribute__((ns_consumed)) object,SEL sel,id coder) { \
    id result=originals[N](object,sel,coder); \
    CWObserve(result,N); \
    return result; \
}
CW_DECODE(0) CW_DECODE(1) CW_DECODE(2) CW_DECODE(3) CW_DECODE(4) CW_DECODE(5)
static IMP const CWReplacements[]={ (IMP)CWDecode0,(IMP)CWDecode1,(IMP)CWDecode2,(IMP)CWDecode3,(IMP)CWDecode4,(IMP)CWDecode5 };
static BOOL CWInstallDecoder(Class cls,SEL sel,NSUInteger slot) {
    if(originals[slot]) return YES;
    if(!cls) return NO;
    Method m=class_getInstanceMethod(cls,sel);
    if(!CWMethod(m,'@',3)) return NO;
    char *arg=method_copyArgumentType(m,2);
    BOOL valid=arg && arg[0]=='@'; free(arg);
    if(!valid) return NO;
    IMP imp=method_getImplementation(m);
    if(!imp||imp==CWReplacements[slot]) return NO;
    originals[slot]=(CWDecoder)imp;
    // Install only on the named class, never an inherited implementation on a general ancestor.
    if(!class_addMethod(cls,sel,CWReplacements[slot],method_getTypeEncoding(m))){
        unsigned n=0; Method *list=class_copyMethodList(cls,&n); Method own=NULL;
        for(unsigned i=0;i<n;i++) if(method_getName(list[i])==sel){own=list[i];break;}
        free(list);
        if(!own){originals[slot]=NULL;return NO;}
        method_setImplementation(own,CWReplacements[slot]);
    }
    return YES;
}
static void CWInstallObservers(void) {
    @synchronized(NSObject.class) {
        NSArray *classes=@[@"CHSWidgetTintParameters",@"CHSGlassOptions",@"CHSWidgetRenderScheme",@"CHSWidgetRenderScheme",@"CHSConfiguredWidgetDescriptor",@"CHSConfiguredWidgetDescriptor"];
        NSArray *selectors=@[@"initWithBSXPCCoder:",@"initWithBSXPCCoder:",@"initWithCoder:",@"initWithBSXPCCoder:",@"initWithCoder:",@"initWithBSXPCCoder:"];
        for(NSUInteger i=0;i<6;i++) CWInstallDecoder(NSClassFromString(classes[i]),NSSelectorFromString(selectors[i]),i);
    }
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
            CWRecord(6,[NSString stringWithFormat:@"baseline encoder %ld -> 2",(long)oldStyle]);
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
    @synchronized(NSObject.class) { CWInstallExact(); }
    CWInstallObservers();
}
void CWLabInstall(void) {
    CWAttempt();
    static dispatch_once_t once;
    dispatch_once(&once,^{dispatch_async(dispatch_get_main_queue(),^{CWAttempt();});});
}
NSString *CWLabRenderReport(NSString *context) {
    CWAttempt();
    CWRecord(7,context);
    BOOL installed[6]; BOOL baseline;
    @synchronized(NSObject.class) { for(NSUInteger i=0;i<6;i++) installed[i]=originals[i]!=NULL; baseline=exactOriginal!=NULL; }
    @synchronized(NSUserDefaults.class) {
        NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
        NSDictionary *counts=[d dictionaryForKey:CWCountKey]?:@{};
        NSMutableString *report=[NSMutableString stringWithFormat:@"NativeMaterialLab 0.1.11\n%@\nOS: %@\nCapture: %@\nContext: %@\nOwn-process decode calls; origin not proven.\n",CWSession(),NSProcessInfo.processInfo.operatingSystemVersionString,NSDate.date,context];
        for(NSUInteger i=0;i<6;i++) [report appendFormat:@"%@ hook=%@ calls=%@\n",CWNames()[i],installed[i]?@"YES":@"NO",counts[CWNames()[i]]?:@0];
        [report appendFormat:@"Baseline hook=%@ calls=%@\n",baseline?@"YES":@"NO",counts[CWNames()[6]]?:@0];
        for(NSString *line in [d arrayForKey:CWLogKey]?:@[]) [report appendFormat:@"%@\n",line];
        return report;
    }
}
#if defined(CW_LAB_TEST)
@interface CWMockTint:NSObject
- (instancetype)initWithBSXPCCoder:(id)coder;
- (NSInteger)filterStyle;
- (double)fraction;
- (BOOL)isClearGlass;
@end
static NSUInteger mockCalls=0;
@implementation CWMockTint
- (instancetype)initWithBSXPCCoder:(id)coder { if((self=[super init])) mockCalls++;return self; }
- (NSInteger)filterStyle {return 4;}
- (double)fraction {return 0.5;}
- (BOOL)isClearGlass {return YES;}
@end
BOOL CWLabTestObserver(void) {
    [NSUserDefaults.standardUserDefaults removeObjectForKey:CWLogKey];
    [NSUserDefaults.standardUserDefaults removeObjectForKey:CWCountKey];
    if(!CWInstallDecoder(CWMockTint.class,@selector(initWithBSXPCCoder:),0)) return NO;
    CWMockTint *obj=[[CWMockTint alloc] initWithBSXPCCoder:nil];
    NSString *report=CWLabRenderReport(@"mock test only");
    return obj && mockCalls==1 && [report containsString:@"Tint/BSXPC hook=YES calls=1"] &&
        [report containsString:@"filterStyle=4"] && [report containsString:@"fraction=0.5000"] &&
        [report containsString:@"isClearGlass=1"] && [report containsString:@"mock test only"];
}
#else
__attribute__((constructor)) static void CWLabEarly(void) { @autoreleasepool {CWAttempt();} }
#endif

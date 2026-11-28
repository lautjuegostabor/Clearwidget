#import <Foundation/Foundation.h>
#import "../Widget/NativeDescriptorLab.h"
int main(void) {
    @autoreleasepool {
        NSCAssert(CWLabStyleForKind(@"CWLabClear")==1,@"clear descriptor");
        NSCAssert(CWLabStyleForKind(@"CWLabBlur")==2,@"blur descriptor");
        for (NSString *kind in @[@"CWLabClearTint08",@"CWLabClearTint16",@"CWLabLightBlur50",@"CWLabLightBlur85"]) {
            NSCAssert(CWLabStyleForKind(kind)==1,@"variants must start from real Clear, not fixed host blur");
        }
        for (NSString *kind in @[@"CWLabSystem",@"CWLabGlass",@"CWLabNativeSDKSmall",@"CWLabNativeSDKMedium",@"CWLabHostGlassSmall",@"CWLabHostGlassMedium",@"ClearWidget",@"Other"]) {
            NSCAssert(CWLabStyleForKind(kind)==0,@"native and unrelated kinds must not enter legacy path");
        }
        NSCAssert(CWLabStyleForKind(nil)==0,@"nil ignored");
        NSCAssert(CWLabStyleForKind(@"CWLabExactGlass")==0,@"exact variant bypasses legacy copy");
        NSCAssert(CWLabUsesExactStyleForKind(@"CWLabExactGlass"),@"exact variant");
        for(NSString *kind in @[@"CWLabSystem",@"CWLabClear",@"CWLabBlur",@"CWLabGlass",@"Other"]) {
            NSCAssert(!CWLabUsesExactStyleForKind(kind),@"original encoder must not modify controls");
        }
        for(NSString *kind in @[@"CWLabExactGlassLight6",@"CWLabExactGlassLight12",@"CWLabExactGlassLight20",@"CWLabExactGlassLight30"]) {
            NSCAssert(!CWLabUsesExactStyleForKind(kind),@"obsolete lightening variants must not be patched");
            NSCAssert(CWLabStyleForKind(kind)==0,@"no legacy Clear or Blur path");
        }
        NSCAssert(!CWLabUsesExactStyleForKind(nil),@"nil ignored");
        NSCAssert(CWLabOpticalCandidateForKind(@"CWLabExactVibrant")==1 && CWLabUsesExactStyleForKind(@"CWLabExactVibrant") && CWLabStyleForKind(@"CWLabExactVibrant")==0,@"candidate isolated");
        NSCAssert(CWLabOpticalCandidateForKind(@"CWLabExactAccented")==2 && CWLabUsesExactStyleForKind(@"CWLabExactAccented") && CWLabStyleForKind(@"CWLabExactAccented")==0,@"candidate isolated");
        NSCAssert(CWLabOpticalCandidateForKind(@"CWLabExactBoth")==3 && CWLabUsesExactStyleForKind(@"CWLabExactBoth") && CWLabStyleForKind(@"CWLabExactBoth")==0,@"candidate isolated");
        NSCAssert(CWLabOpticalCandidateForKind(@"CWLabExactFixedBackground")==4 && CWLabUsesExactStyleForKind(@"CWLabExactFixedBackground") && CWLabStyleForKind(@"CWLabExactFixedBackground")==0,@"candidate isolated");
        NSCAssert(CWLabOpticalCandidateForKind(@"CWLabExactGlass")==0,@"baseline unchanged");
        for(NSString *kind in @[@"CWLabExactLightScheme",@"CWLabExactDarkScheme"]){
            NSCAssert(CWLabUsesExactStyleForKind(kind) && CWLabStyleForKind(kind)==0 && CWLabOpticalCandidateForKind(kind)==0,@"same exact descriptor, no flag mutations");
        }
        NSCAssert(CWLabOpticalCandidateForKind(@"ClearWidget")==0,@"production untouched");
        NSString *report=CWLabTestTrace();
        NSCAssert([report containsString:@"object glassOptions"],@"object key traced");
        NSCAssert([report containsString:@"filterStyle = 3"],@"optical integer traced");
        NSCAssert([report containsString:@"wantsSubduedGlass = 1"],@"optical boolean traced");
        NSCAssert(![report containsString:@"private-test-value"],@"no object contents exposed");
        NSCAssert([report containsString:@"mock only"],@"mock status distinguished");
        NSLog(@"Scope and archive trace tests passed; exact variant isolated.");
    }
    return 0;
}

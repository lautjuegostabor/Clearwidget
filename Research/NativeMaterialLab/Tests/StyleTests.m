#import <Foundation/Foundation.h>
#import "../Widget/NativeDescriptorLab.h"
int main(void) {
    @autoreleasepool {
        NSCAssert(CWLabUsesExactStyleForKind(@"CWLabExactGlass"),@"baseline preserved");
        for(NSString *kind in @[@"ClearWidget",@"CWLabClear",@"CWLabBlur",@"CWLabExactLightScheme",@"CWLabExactDarkScheme",@"CWLabExactVibrant",@"Other"]) {
            NSCAssert(!CWLabUsesExactStyleForKind(kind),@"no other kind");
        }
        NSCAssert(!CWLabUsesExactStyleForKind(nil),@"nil ignored");
        NSCAssert(CWLabTestObserver(),@"mock init returns intact object, exactly one original call and correct passive readback");
        NSLog(@"Passive observation and baseline scope tests passed");
    }
    return 0;
}

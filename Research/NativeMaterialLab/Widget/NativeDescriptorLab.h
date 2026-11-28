#import <Foundation/Foundation.h>
void CWLabInstall(void);
BOOL CWLabUsesExactStyleForKind(NSString * _Nullable kind);
NSString * _Nonnull CWLabRenderReport(NSString * _Nonnull context);
#if defined(CW_LAB_TEST)
BOOL CWLabTestObserver(void);
#endif

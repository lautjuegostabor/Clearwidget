#import <Foundation/Foundation.h>
void CWLabInstall(void);
NSInteger CWLabStyleForKind(NSString *kind);

BOOL CWLabUsesExactStyleForKind(NSString *kind);

NSString * _Nonnull CWLabTraceReport(void);
#if defined(CW_LAB_TEST)
NSString * _Nonnull CWLabTestTrace(void);
#endif

NSUInteger CWLabOpticalCandidateForKind(NSString *kind);

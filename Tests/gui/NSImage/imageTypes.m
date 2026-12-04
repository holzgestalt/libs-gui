#import "Testing.h"
#import <Foundation/Foundation.h>
#import <AppKit/NSImageRep.h>

@interface TypesRep : NSImageRep
@end

@implementation TypesRep
+ (NSArray *) imageUnfilteredFileTypes
{
  return [NSArray arrayWithObjects: @"png", @"tiff", @"tif", @"TIF", nil];
}
@end

int main(void)
{
  START_SET("NSImageRep imageUnfilteredTypes")

  PASS_EQUAL([TypesRep imageUnfilteredTypes],
    ([NSArray arrayWithObjects: @"public.png", @"public.tiff", nil]),
    "the types of the file extensions, each once");

  END_SET("NSImageRep imageUnfilteredTypes")
  return 0;
}

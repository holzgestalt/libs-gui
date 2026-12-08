/* +autosavesInPlace, +preservesVersions and +autosavesDrafts are NO by
   default, as on macOS.  A document whose class autosaves in place and
   that has a file is autosaved to that file with
   NSAutosaveInPlaceOperation, which leaves it unedited.
   Checked against AppKit. */
#import "Testing.h"
#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSProcessInfo.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSDocument.h>

@interface InPlaceDocument : NSDocument
{
@public
  NSString *text;
  NSInteger operation;
}
@end

@implementation InPlaceDocument
+ (BOOL) autosavesInPlace
{
  return YES;
}
/* A test tool has no Info.plist that lists its document types. */
+ (BOOL) isNativeType: (NSString *)type
{
  return YES;
}
+ (NSArray *) writableTypes
{
  return [NSArray arrayWithObject: @"public.plain-text"];
}
- (BOOL) writeToURL: (NSURL *)url
	     ofType: (NSString *)type
   forSaveOperation: (NSSaveOperationType)op
originalContentsURL: (NSURL *)orig
	      error: (NSError **)error
{
  operation = op;
  return [super writeToURL: url ofType: type forSaveOperation: op
       originalContentsURL: orig error: error];
}
- (NSData *) dataOfType: (NSString *)type error: (NSError **)error
{
  return [text dataUsingEncoding: NSUTF8StringEncoding];
}
- (BOOL) readFromData: (NSData *)data ofType: (NSString *)type
		error: (NSError **)error
{
  return YES;
}
@end

int main(int argc, const char **argv)
{
  START_SET("NSDocument autosavesInPlace")

  PASS(NO == [NSDocument autosavesInPlace], "autosavesInPlace is NO");
  PASS(NO == [NSDocument preservesVersions], "preservesVersions is NO");
  PASS(NO == [NSDocument autosavesDrafts], "autosavesDrafts is NO");
  PASS([InPlaceDocument autosavesInPlace], "a subclass can opt in");
  PASS(NSAutosaveElsewhereOperation == 3
    && NSAutosaveInPlaceOperation == 4 && NSAutosaveAsOperation == 5,
    "the autosave operations have macOS's values");

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
    [NSString stringWithFormat: @"autosavesInPlace-%d.txt",
      [[NSProcessInfo processInfo] processIdentifier]]];
  NSURL *url = [NSURL fileURLWithPath: path];
  InPlaceDocument *doc;
  NSString *saved;

  [@"old" writeToFile: path atomically: NO
	     encoding: NSUTF8StringEncoding error: NULL];
  doc = AUTORELEASE([[InPlaceDocument alloc] init]);
  [doc setFileURL: url];
  [doc setFileType: @"public.plain-text"];
  doc->text = @"new";
  [doc updateChangeCount: NSChangeDone];
  PASS([doc isDocumentEdited], "the document is edited");

  [doc autosaveDocumentWithDelegate: nil didAutosaveSelector: NULL
			contextInfo: NULL];
  /* macOS saves asynchronously, so wait for it. */
  {
    NSDate *limit = [NSDate dateWithTimeIntervalSinceNow: 5.0];

    while ([doc isDocumentEdited] && [limit timeIntervalSinceNow] > 0)
      {
	[[NSRunLoop currentRunLoop] runMode: NSDefaultRunLoopMode
				 beforeDate: [NSDate dateWithTimeIntervalSinceNow: 0.05]];
      }
  }
  saved = [NSString stringWithContentsOfFile: path
				    encoding: NSUTF8StringEncoding error: NULL];
  PASS_EQUAL(saved, @"new", "autosaving writes the document's file");
  PASS(doc->operation == NSAutosaveInPlaceOperation,
    "the document is written with NSAutosaveInPlaceOperation");
  PASS(NO == [doc isDocumentEdited], "the document is no longer edited");
  PASS([doc autosavedContentsFileURL] == nil, "there is no autosave file");

  [[NSFileManager defaultManager] removeItemAtPath: path error: NULL];
  [[NSFileManager defaultManager] removeItemAtPath:
    [path stringByAppendingString: @"~"] error: NULL];
  END_SET("NSDocument autosavesInPlace")
  return 0;
}

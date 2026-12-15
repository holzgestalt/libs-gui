/* +autosavesInPlace, +preservesVersions and +autosavesDrafts are NO by
   default, as on macOS.  A document whose class autosaves in place and
   that has a file is autosaved to that file with
   NSAutosaveInPlaceOperation, which leaves it unedited.
   Checked against AppKit. */
#import "Testing.h"
#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSError.h>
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
#ifdef GNUSTEP
  NSError *autosavingError;
  BOOL editWhileSaving;
  BOOL editedAtSaveCompletion;
#endif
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
  BOOL written;
  operation = op;
  written = [super writeToURL: url ofType: type forSaveOperation: op
          originalContentsURL: orig error: error];
#ifdef GNUSTEP
  if (written && editWhileSaving)
    [self updateChangeCount: NSChangeDone];
#endif
  return written;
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
#ifdef GNUSTEP
- (BOOL) checkAutosavingSafetyAndReturnError: (NSError **)error
{
  if (autosavingError == nil)
    return [super checkAutosavingSafetyAndReturnError: error];
  if (error != NULL)
    *error = autosavingError;
  return NO;
}
- (void) updateChangeCountWithToken: (id)token
                  forSaveOperation: (NSSaveOperationType)op
{
  editedAtSaveCompletion = [self isDocumentEdited];
  [super updateChangeCountWithToken: token forSaveOperation: op];
}
#endif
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

#ifdef GNUSTEP
  {
    NSFileManager *manager = [NSFileManager defaultManager];
    NSString *type = [doc fileType];
    NSError *error = nil;

    PASS(![doc isLocked], "a writable document is unlocked");
    PASS(doc->editedAtSaveCompletion,
      "the token callback sees the edited state before clearing it");
    doc->autosavingError = [NSError errorWithDomain: @"AutosaveSafetyTest"
                                             code: 1 userInfo: nil];
    doc->text = @"approved";
    [doc updateChangeCount: NSChangeDone];
    PASS(![doc saveToURL: url ofType: type
        forSaveOperation: NSAutosaveInPlaceOperation error: &error]
      && error == doc->autosavingError, "a safety veto is returned to the caller");
    saved = [NSString stringWithContentsOfFile: path
                                     encoding: NSUTF8StringEncoding error: NULL];
    PASS_EQUAL(saved, @"new", "a safety veto leaves the file intact");
    PASS([doc hasUnautosavedChanges], "a safety veto preserves unsaved changes");

    PASS([manager setAttributes: @{NSFilePosixPermissions: @0400}
                   ofItemAtPath: path error: NULL], "made the file read-only");
    /* A privileged test process can write to a file with mode 0400. */
    if (![manager isWritableFileAtPath: path])
      {
        PASS([doc isLocked], "a read-only document is locked");
        PASS(![doc saveToURL: url ofType: type
            forSaveOperation: NSSaveOperation error: NULL],
          "an explicit save cannot replace a read-only document");
      }
    [doc unlockDocument: nil];
    PASS(![doc isLocked], "unlocking restores write access");
    PASS([doc saveToURL: url ofType: type
        forSaveOperation: NSAutosaveInPlaceOperation error: NULL],
      "unlocking allows subsequent in-place autosaves");
    saved = [NSString stringWithContentsOfFile: path
                                     encoding: NSUTF8StringEncoding error: NULL];
    PASS_EQUAL(saved, @"approved", "autosaving after unlock writes the file");

    [doc updateChangeCount: NSChangeDone];
    doc->editWhileSaving = YES;
    PASS([doc saveToURL: url ofType: type
        forSaveOperation: NSAutosaveInPlaceOperation error: NULL],
      "in-place save succeeds when another edit arrives during the write");
    PASS([doc isDocumentEdited] && [doc hasUnautosavedChanges],
      "the edit made during the write remains pending");
    [doc updateChangeCount: NSChangeUndone];
    PASS(![doc isDocumentEdited] && ![doc hasUnautosavedChanges],
      "undoing the later edit returns to the contents saved in place");
  }

  {
    NSDocument *document = AUTORELEASE([[NSDocument alloc] init]);
    id first, second;

    [document updateChangeCount: NSChangeDone];
    first = [document changeCountTokenForSaveOperation: NSSaveOperation];
    [document updateChangeCount: NSChangeDone];
    second = [document changeCountTokenForSaveOperation: NSSaveOperation];
    [document updateChangeCount: NSChangeDone];
    [document updateChangeCountWithToken: first forSaveOperation: NSSaveOperation];
    [document updateChangeCountWithToken: second forSaveOperation: NSSaveOperation];
    PASS([document isDocumentEdited], "completing two saves retains a later edit");
    [document updateChangeCount: NSChangeUndone];
    PASS(![document isDocumentEdited], "the second token uses an absolute change position");

    [document updateChangeCount: NSChangeDone];
    first = [document changeCountTokenForSaveOperation: NSSaveToOperation];
    [document updateChangeCountWithToken: first forSaveOperation: NSSaveToOperation];
    PASS([document isDocumentEdited], "saving a copy does not mark the document clean");
    first = [document changeCountTokenForSaveOperation: NSAutosaveElsewhereOperation];
    [document updateChangeCountWithToken: first forSaveOperation: NSAutosaveElsewhereOperation];
    PASS([document isDocumentEdited] && ![document hasUnautosavedChanges],
      "autosaving elsewhere clears only the autosave count");

    first = [document changeCountTokenForSaveOperation: NSSaveOperation];
    [document updateChangeCount: NSChangeUndone];
    [document updateChangeCount: NSChangeDone];
    [document updateChangeCountWithToken: first forSaveOperation: NSSaveOperation];
    PASS([document isDocumentEdited], "a different edit at the saved position remains pending");
  }
#endif

  [[NSFileManager defaultManager] removeItemAtPath: path error: NULL];
  [[NSFileManager defaultManager] removeItemAtPath:
    [path stringByAppendingString: @"~"] error: NULL];
  END_SET("NSDocument autosavesInPlace")
  return 0;
}

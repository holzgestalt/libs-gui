#include "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSDocument.h>
#import <AppKit/NSDocumentController.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSWindowController.h>

/* Supply a deterministic window order independently of the display backend. */
@interface TestDocumentApplication : NSApplication
{
@public
  NSArray *testWindows;
  NSWindow *testMainWindow;
}
@end

@implementation TestDocumentApplication
- (NSArray *) orderedWindows
{
  return testWindows;
}

- (NSWindow *) mainWindow
{
  return testMainWindow;
}
@end

static NSWindow *documentWindow(NSDocument *document)
{
  NSWindow *window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(0, 0, 100, 100)
    styleMask: NSWindowStyleMaskTitled
    backing: NSBackingStoreBuffered
    defer: YES]);
  if (document != nil)
    {
      NSWindowController *controller = AUTORELEASE([[NSWindowController alloc]
        initWithWindow: window]);
      [document addWindowController: controller];
    }
  return window;
}

int main(void)
{
  START_SET("NSApplication orderedDocuments")

  NS_DURING
    {
      [TestDocumentApplication sharedApplication];
    }
  NS_HANDLER
    {
      if ([[localException name] isEqualToString: NSInternalInconsistencyException])
        SKIP("Could not initialize GNUstep backend: %s", [[localException reason] UTF8String])
      else
        [localException raise];
    }
  NS_ENDHANDLER

  TestDocumentApplication *app = (TestDocumentApplication *)NSApp;
  NSDocumentController *controller = [NSDocumentController sharedDocumentController];
  NSArray *documents = [app orderedDocuments];
  PASS(documents != nil && [documents firstObject] == nil,
       "No open documents yields an empty array");

  NSDocument *first = AUTORELEASE([[NSDocument alloc] init]);
  NSDocument *second = AUTORELEASE([[NSDocument alloc] init]);
  NSDocument *hidden = AUTORELEASE([[NSDocument alloc] init]);
  [controller addDocument: first];
  [controller addDocument: second];
  [controller addDocument: hidden];

  NSWindow *firstWindow = documentWindow(first);
  NSWindow *secondWindow = documentWindow(second);
  NSWindow *extraWindow = documentWindow(second);
  NSWindow *utilityWindow = documentWindow(nil);
  app->testWindows = [NSArray arrayWithObjects: utilityWindow, secondWindow,
    extraWindow, firstWindow, nil];

  PASS_EQUAL([app orderedDocuments],
    ([NSArray arrayWithObjects: second, first, hidden, nil]),
    "Window order excludes utility windows and duplicates, and includes windowless documents");

  app->testMainWindow = firstWindow;
  PASS_EQUAL([app orderedDocuments],
    ([NSArray arrayWithObjects: first, second, hidden, nil]),
    "The current document comes first even if the backend window order differs");

  [controller removeDocument: first];
  PASS_EQUAL([app orderedDocuments],
    ([NSArray arrayWithObjects: second, hidden, nil]),
    "Removing a document excludes it even if its window still exists");

  [controller removeDocument: second];
  [controller removeDocument: hidden];
  app->testMainWindow = nil;
  app->testWindows = nil;
  PASS_EQUAL([app orderedDocuments], [NSArray array],
    "Closing all documents returns an empty array again");

  END_SET("NSApplication orderedDocuments")
  return 0;
}

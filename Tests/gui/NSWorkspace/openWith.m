/* The applications that can open a URL, and opening URLs in one of them. */
#import <AppKit/AppKit.h>
#import "Testing.h"

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSWorkspace *ws;
  NSURL *odd = [NSURL fileURLWithPath: @"/tmp/file.gnustep-nothing-opens-this"];
  NSURL *missing = [NSURL fileURLWithPath: @"/no/such/Application.app"];
  NSError *error = nil;
  NSArray *apps;

  START_SET("NSWorkspace open with")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER
  ws = [NSWorkspace sharedWorkspace];

  apps = [ws URLsForApplicationsToOpenURL: odd];
  PASS(apps != nil && [apps count] == 0,
    "no application opens a file of an unknown kind");
  PASS([[ws URLsForApplicationsToOpenURL: nil] count] == 0,
    "nor a URL that isn't there");

  apps = [ws URLsForApplicationsToOpenURL:
    [NSURL fileURLWithPath: @"/tmp/notes.txt"]];
  if ([ws URLForApplicationToOpenURL: [NSURL fileURLWithPath: @"/tmp/notes.txt"]])
    {
      PASS_EQUAL([apps firstObject],
        [ws URLForApplicationToOpenURL: [NSURL fileURLWithPath: @"/tmp/notes.txt"]],
        "the application -openURL: uses comes first");
      PASS([apps count] == [[NSSet setWithArray: apps] count],
        "and each comes once");
    }

  PASS([ws openURLs: [NSArray arrayWithObject: odd]
       withApplicationAtURL: missing
                    options: NSWorkspaceLaunchDefault
              configuration: nil
                      error: &error] == nil
    && [error code] == NSFileNoSuchFileError
    && [[[error userInfo] objectForKey: NSURLErrorKey] isEqual: missing],
    "an application that isn't there opens nothing");
  END_SET("NSWorkspace open with")
  [arp release];
  return 0;
}

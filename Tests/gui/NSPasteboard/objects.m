/*
copyright 2026 Free Software Foundation, Inc.

Writing and reading objects with -writeObjects: and
-readObjectsForClasses:options:.
*/

#include "Testing.h"

#include <Foundation/NSArray.h>
#include <Foundation/NSAutoreleasePool.h>
#include <Foundation/NSDictionary.h>
#include <Foundation/NSString.h>
#include <Foundation/NSURL.h>
#include <Foundation/NSValue.h>
#include <AppKit/NSPasteboard.h>

int main(int argc, char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);
  NSURL		*file = [NSURL fileURLWithPath: @"/tmp/a.txt"];
  NSURL		*other = [NSURL fileURLWithPath: @"/tmp/b.txt"];
  NSURL		*web = [NSURL URLWithString: @"https://example.com/x"];
  NSDictionary	*filesOnly;
  NSPasteboard	*pb;
  NSArray	*objects;
  id		object;

  filesOnly = [NSDictionary dictionaryWithObject: [NSNumber numberWithBool: YES]
    forKey: NSPasteboardURLReadingFileURLsOnlyKey];

  /* The protocols, without a pasteboard server. */
  PASS([[file writableTypesForPasteboard: nil]
    containsObject: NSFilenamesPboardType],
    "a file URL is written as NSFilenamesPboardType");
  PASS([[web writableTypesForPasteboard: nil]
    containsObject: NSFilenamesPboardType] == NO,
    "a web URL is not written as NSFilenamesPboardType");
  PASS_EQUAL([file pasteboardPropertyListForType: NSFilenamesPboardType],
    [NSArray arrayWithObject: @"/tmp/a.txt"],
    "a file URL gives its path for NSFilenamesPboardType");
  PASS_EQUAL([web pasteboardPropertyListForType: NSURLPboardType],
    @"https://example.com/x", "a URL gives its string for NSURLPboardType");
  object = AUTORELEASE([[NSURL alloc]
    initWithPasteboardPropertyList: @"https://example.com/x"
			    ofType: NSURLPboardType]);
  PASS_EQUAL(object, web, "NSURL reads NSURLPboardType");
  object = AUTORELEASE([[NSString alloc]
    initWithPasteboardPropertyList: @"text" ofType: NSStringPboardType]);
  PASS_EQUAL(object, @"text", "NSString reads NSStringPboardType");
  PASS([[NSString alloc] initWithPasteboardPropertyList: [NSArray array]
    ofType: NSStringPboardType] == nil,
    "NSString reads nothing from an array");

  /* Through a pasteboard. */
  testHopeful = YES;
  pb = [NSPasteboard pasteboardWithUniqueName];

  [pb clearContents];
  PASS(([pb writeObjects: [NSArray arrayWithObjects: file, other, nil]]),
    "-writeObjects: writes file URLs");
  objects = [pb readObjectsForClasses: [NSArray arrayWithObject: [NSURL class]]
			      options: nil];
  PASS_EQUAL(objects, ([NSArray arrayWithObjects: file, other, nil]),
    "-readObjectsForClasses:options: reads a URL for each file");
  PASS_EQUAL([pb propertyListForType: NSFilenamesPboardType],
    ([NSArray arrayWithObjects: @"/tmp/a.txt", @"/tmp/b.txt", nil]),
    "the file URLs are in NSFilenamesPboardType");
  objects = [pb readObjectsForClasses:
    [NSArray arrayWithObject: [NSString class]] options: nil];
  PASS_EQUAL(objects, [NSArray arrayWithObject: [file absoluteString]],
    "a file URL can be read as a string");

  [pb clearContents];
  PASS([pb writeObjects: [NSArray arrayWithObject: web]],
    "-writeObjects: writes a web URL");
  objects = [pb readObjectsForClasses: [NSArray arrayWithObject: [NSURL class]]
			      options: nil];
  PASS_EQUAL(objects, [NSArray arrayWithObject: web], "the URL is read back");
  PASS([pb canReadObjectForClasses: [NSArray arrayWithObject: [NSURL class]]
			   options: filesOnly] == NO,
    "NSPasteboardURLReadingFileURLsOnlyKey leaves out web URLs");

  [pb clearContents];
  PASS([pb writeObjects: [NSArray arrayWithObject: @"just text"]],
    "-writeObjects: writes a string");
  PASS_EQUAL([pb stringForType: NSStringPboardType], @"just text",
    "the string is in NSStringPboardType");
  PASS([pb canReadObjectForClasses: [NSArray arrayWithObject: [NSURL class]]
			   options: nil] == NO,
    "a string is not read as a URL");
  objects = [pb readObjectsForClasses: [NSArray arrayWithObjects:
    [NSURL class], [NSString class], nil] options: nil];
  PASS_EQUAL(objects, [NSArray arrayWithObject: @"just text"],
    "the first class that can read it is used");
  PASS([pb writeObjects: [NSArray arrayWithObject: [NSArray array]]] == NO,
    "-writeObjects: refuses objects that don't conform");
  testHopeful = NO;

  [pb releaseGlobally];
  DESTROY(arp);
  return 0;
}

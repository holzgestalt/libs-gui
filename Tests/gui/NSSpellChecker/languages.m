/* The spell checker names its languages by locale identifiers, as macOS
   does, though the spell servers name them as GNUstep does. */
#include "Testing.h"
#import <AppKit/AppKit.h>

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSSpellChecker languages")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSSpellChecker *checker = [NSSpellChecker sharedSpellChecker];
  NSArray *languages = [checker availableLanguages];
  NSEnumerator *e = [languages objectEnumerator];
  NSString *language;
  BOOL identifiers = YES;

  while ((language = [e nextObject]) != nil)
    {
      if (![[NSLocale canonicalLocaleIdentifierFromString: language]
	isEqualToString: language])
	identifiers = NO;
    }
  PASS(identifiers, "the available languages are locale identifiers: %s",
    [[languages description] UTF8String])
  PASS([checker language] == nil
    || [[NSLocale canonicalLocaleIdentifierFromString: [checker language]]
      isEqualToString: [checker language]],
    "the checker's language is a locale identifier: %s",
    [[checker language] UTF8String])
  if ([languages count] > 0)
    {
      NSString *first = [languages objectAtIndex: 0];

      PASS([checker setLanguage: first], "an available language can be set")
      PASS_EQUAL([checker language], first, "and is the checker's language")
    }
  PASS(![checker setLanguage: @"xx_YY"], "a language without a server isn't set")
  END_SET("NSSpellChecker languages")

  DESTROY(arp);
  return 0;
}

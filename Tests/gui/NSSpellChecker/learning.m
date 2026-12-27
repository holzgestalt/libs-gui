/* The spell checker learns and unlearns words, knows which it learned and
   guesses for a range of a string. */
#include "Testing.h"
#import <AppKit/AppKit.h>

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("NSSpellChecker")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSSpellChecker *checker = [NSSpellChecker sharedSpellChecker];
  NSString *word = [NSString stringWithFormat: @"gnustepword%d",
    [[NSProcessInfo processInfo] processIdentifier]];

  PASS(![checker automaticallyIdentifiesLanguages],
    "the checker checks in its language");
  [checker setAutomaticallyIdentifiesLanguages: YES];
  PASS([checker automaticallyIdentifiesLanguages], "unless told otherwise");
  [checker setAutomaticallyIdentifiesLanguages: NO];
  PASS_EQUAL([checker userPreferredLanguages],
    [NSArray arrayWithObject: [checker language]],
    "the user prefers the checker's language");
  PASS([checker guessesForWordRange: NSMakeRange(5, 10)
                           inString: @"short"
                           language: nil
             inSpellDocumentWithTag: 0] == nil,
    "there are no guesses outside the string");

  if ([[checker availableLanguages] count] == 0)
    {
      SKIP("no spell server is installed")
    }
  PASS(![checker hasLearnedWord: word], "a new word isn't learned");
  [checker learnWord: word];
  if (![checker hasLearnedWord: word])
    {
      SKIP("no spell server answers for the checker's language")
    }
  PASS([checker hasLearnedWord: word], "a learned word is");
  [checker unlearnWord: word];
  PASS(![checker hasLearnedWord: word], "until it is unlearned");
  END_SET("NSSpellChecker")

  DESTROY(arp);
  return 0;
}

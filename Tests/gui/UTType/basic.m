/* The file types, what they conform to and how they are found. */
#include "Testing.h"
#include <Foundation/Foundation.h>
#include <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

int
main(int argc, char **argv)
{
  START_SET("UTType")
    UTType	*type;

    PASS_EQUAL([UTTypePNG identifier], @"public.png", "UTTypePNG is there");
    PASS([UTTypePNG conformsToType: UTTypeImage], "PNG is an image");
    PASS([UTTypePNG conformsToType: UTTypeItem], "through all levels");
    PASS([UTTypePNG conformsToType: UTTypePNG], "and it is itself");
    PASS(![UTTypePNG isSubtypeOfType: UTTypePNG], "but not its own subtype");
    PASS(![UTTypePNG conformsToType: UTTypeText], "PNG isn't text");

    PASS_EQUAL([UTType typeWithFilenameExtension: @"JPG"], UTTypeJPEG,
      "an extension is found in any case");
    PASS_EQUAL([UTType typeWithFilenameExtension: @"mp4"], UTTypeMPEG4Movie,
      "a shared extension has the more usual type");
    PASS_EQUAL([UTType typeWithMIMEType: @"text/html"], UTTypeHTML,
      "a MIME type is found");
    PASS([UTType typeWithIdentifier: @"not.a.type"] == nil,
      "an unknown identifier has no type");

    type = [UTType typeWithFilenameExtension: @"unheardof"];
    PASS([type isDynamic], "an unknown extension has a dynamic type");
    PASS_EQUAL([type preferredFilenameExtension], @"unheardof",
      "which knows its extension");
    PASS([type conformsToType: UTTypeData], "and is data");
    PASS_EQUAL([UTType typeWithIdentifier: [type identifier]], type,
      "and is found by its identifier");
  END_SET("UTType")

  return 0;
}

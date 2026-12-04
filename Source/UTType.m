/*
   UTType.m

   A type of file or data.

   Copyright (C) 2026 Free Software Foundation, Inc.

   This file is part of the GNUstep GUI Library.

   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.

   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.	 See the GNU
   Lesser General Public License for more details.

   You should have received a copy of the GNU Lesser General Public
   License along with this library; see the file COPYING.LIB.
   If not, see <http://www.gnu.org/licenses/> or write to the 
   Free Software Foundation, 51 Franklin Street, Fifth Floor, 
   Boston, MA 02110-1301, USA.
*/

#import <Foundation/NSArray.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSEnumerator.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSString.h>

#import "UniformTypeIdentifiers/UniformTypeIdentifiers.h"

/* The identifier of a dynamic type is this and the filename extension. */
#define DYNAMIC_PREFIX @"dyn.gnustep."

/* Identifier, the types it conforms to, filename extensions, MIME types and
   description.  When types share an extension, the first one is its type. */
static const char * const knownTypes[][5] = {
  {"com.adobe.encapsulated-postscript", "com.adobe.postscript",
    "eps", "",
    "Encapsulated PostScript"},
  {"com.adobe.fea", "public.text",
    "fea", "",
    "OpenType Feature File"},
  {"com.adobe.illustrator.ai-image", "public.image",
    "ai", "",
    "Adobe Illustrator document"},
  {"com.adobe.pdf", "public.composite-content public.data",
    "pdf", "application/pdf",
    "PDF document"},
  {"com.adobe.photoshop-image", "public.image",
    "psd", "image/vnd.adobe.photoshop image/photoshop image/x-photoshop image/psd application/photoshop",
    "Adobe Photoshop document"},
  {"com.adobe.postscript", "public.composite-content public.data",
    "ps", "application/postscript",
    "PostScript"},
  {"com.adobe.postscript-font", "public.font",
    "", "",
    "PostScript font"},
  {"com.adobe.postscript-pfa-font", "com.adobe.postscript-font",
    "pfa", "",
    "PostScript Type 1 outline font"},
  {"com.adobe.postscript-pfb-font", "com.adobe.postscript-font",
    "pfb", "",
    "PostScript Type 1 outline font"},
  {"com.adobe.raw-image", "public.camera-raw-image",
    "dng", "image/x-adobe-dng",
    "Adobe raw image"},
  {"com.apple.alias-file", "com.apple.resolvable public.data",
    "", "",
    "alias"},
  {"com.apple.applescript.script", "public.script",
    "scpt", "",
    "AppleScript"},
  {"com.apple.applescript.script-bundle", "com.apple.bundle com.apple.package",
    "scptd", "",
    "Script bundle"},
  {"com.apple.applescript.text", "public.script",
    "applescript", "",
    "AppleScript text"},
  {"com.apple.application", "public.executable",
    "", "",
    "application"},
  {"com.apple.application-and-system-extension", "com.apple.xpc-service",
    "appex", "",
    "Application and System Extension"},
  {"com.apple.application-bundle", "com.apple.application com.apple.localizable-name-bundle com.apple.package",
    "app", "",
    "application"},
  {"com.apple.application-icon", "",
    "", "",
    "Application Icon"},
  {"com.apple.archive", "public.archive public.data",
    "aar yaa", "",
    "Apple Archive"},
  {"com.apple.arobject", "public.data",
    "arobject", "",
    "AR Reference Object"},
  {"com.apple.bookmark", "com.apple.resolvable public.data",
    "", "",
    "bookmark"},
  {"com.apple.bundle", "public.directory",
    "", "",
    "bundle"},
  {"com.apple.disk-image", "public.data public.disk-image",
    "", "",
    "Disk Image"},
  {"com.apple.disk-image-udif", "com.apple.disk-image",
    "dmg udif img", "application/x-apple-diskimage",
    "Disk Image"},
  {"com.apple.dt.interfacebuilder.document.storyboard", "public.xml",
    "storyboard", "",
    "Interface Builder Storyboard"},
  {"com.apple.flat-rtfd", "public.composite-content public.data",
    "", "",
    "rich text with attachments (RTFD) data"},
  {"com.apple.framework", "com.apple.bundle",
    "framework", "",
    "framework"},
  {"com.apple.haptics.ahap", "public.haptics-content public.json",
    "ahap", "",
    "Apple Haptics Audio Pattern"},
  {"com.apple.icns", "public.image",
    "icns", "",
    "Apple icon image"},
  {"com.apple.installer-package-archive", "public.archive public.data",
    "pkg mpkg", "",
    "Installer package archive"},
  {"com.apple.interfacebuilder.document.cocoa", "public.xml",
    "xib", "",
    "Interface Builder XML"},
  {"com.apple.internet-location", "public.data public.stored-url",
    "", "",
    "internet location"},
  {"com.apple.linkpresentation.metadata", "public.data",
    "", "",
    "Link Presentation URL Metadata"},
  {"com.apple.live-photo", "",
    "", "",
    "Live Photo"},
  {"com.apple.localizable-name-bundle", "com.apple.bundle",
    "", "",
    "bundle"},
  {"com.apple.log", "public.log public.plain-text",
    "log", "",
    "text"},
  {"com.apple.m4v-video", "public.mpeg-4",
    "m4v", "video/x-m4v",
    "Apple MPEG-4 movie"},
  {"com.apple.metadata-importer", "com.apple.plugin",
    "mdimporter", "",
    "Spotlight importer"},
  {"com.apple.mount-point", "com.apple.resolvable public.item",
    "", "",
    "mount point"},
  {"com.apple.package", "public.directory",
    "", "",
    "Package"},
  {"com.apple.plugin", "com.apple.bundle com.apple.package",
    "plugin", "",
    "plug-in"},
  {"com.apple.property-list", "public.data",
    "plist", "",
    "property list"},
  {"com.apple.protected-mpeg-4-audio", "public.audio",
    "m4p", "",
    "protected MPEG-4 audio"},
  {"com.apple.protected-mpeg-4-video", "com.apple.m4v-video",
    "", "",
    "protected MPEG-4 movie"},
  {"com.apple.quicklook-generator", "com.apple.plugin",
    "qlgenerator", "",
    "QuickLook preview generator"},
  {"com.apple.quicktime-movie", "public.movie",
    "mov qt", "video/quicktime",
    "QuickTime movie"},
  {"com.apple.reality", "public.data",
    "reality", "model/vnd.reality",
    "Reality File"},
  {"com.apple.resolvable", "",
    "", "",
    "resolvable"},
  {"com.apple.rtfd", "com.apple.package public.composite-content",
    "rtfd", "",
    "rich text with attachments (RTFD)"},
  {"com.apple.scenekit.scene", "public.3d-content public.data",
    "scn scnz", "",
    "SceneKit serialized format"},
  {"com.apple.systempreference.prefpane", "com.apple.bundle com.apple.package",
    "prefpane", "",
    "System Preference pane"},
  {"com.apple.truetype-datafork-suitcase-font", "public.truetype-font",
    "dfont", "",
    "TrueType datafork font"},
  {"com.apple.webarchive", "public.composite-content public.data",
    "webarchive", "application/x-webarchive",
    "web archive"},
  {"com.apple.xcode.strings-text", "public.text",
    "strings", "",
    "Localizable Strings"},
  {"com.apple.xpc-service", "com.apple.bundle com.apple.package",
    "xpc", "",
    "XPC Service"},
  {"com.canon.cr2-raw-image", "public.camera-raw-image",
    "cr2", "image/x-canon-cr2",
    "Canon CR2 raw image"},
  {"com.canon.cr3-raw-image", "public.camera-raw-image",
    "cr3", "image/x-canon-cr3",
    "Canon CR3 raw image"},
  {"com.compuserve.gif", "public.image",
    "gif", "image/gif",
    "GIF image"},
  {"com.fuji.raw-image", "public.camera-raw-image",
    "raf", "image/x-fuji-raf",
    "Fuji raw image"},
  {"com.ilm.openexr-image", "public.image",
    "exr", "",
    "OpenEXR image"},
  {"com.microsoft.advanced-systems-format", "public.audiovisual-content",
    "asf", "video/x-ms-asf",
    "Microsoft Advanced Systems Format"},
  {"com.microsoft.bmp", "public.image",
    "bmp dib", "image/bmp",
    "Windows BMP image"},
  {"com.microsoft.excel.xls", "public.composite-content public.data public.spreadsheet",
    "xls", "application/vnd.ms-excel application/msexcel",
    "Microsoft Excel 97-2004 worksheet"},
  {"com.microsoft.ico", "public.image",
    "ico", "image/vnd.microsoft.icon",
    "Windows icon image"},
  {"com.microsoft.internet-shortcut", "public.data public.stored-url",
    "url", "",
    "Windows Internet shortcut"},
  {"com.microsoft.powerpoint.ppt", "public.composite-content public.data public.presentation",
    "ppt", "application/vnd.ms-powerpoint application/mspowerpoint",
    "Microsoft PowerPoint 97-2004 presentation"},
  {"com.microsoft.waveform-audio", "public.audio",
    "wav wave bwf", "audio/vnd.wave audio/wav audio/wave audio/x-wav",
    "Waveform audio"},
  {"com.microsoft.windows-executable", "public.data public.executable",
    "exe", "application/x-msdownload",
    "Microsoft Windows application"},
  {"com.microsoft.windows-media-wmv", "com.microsoft.advanced-systems-format public.movie",
    "wmv", "video/x-ms-wmv",
    "Windows media"},
  {"com.microsoft.word.doc", "public.composite-content public.data",
    "doc", "application/msword",
    "Microsoft Word 97-2004 document"},
  {"com.netscape.javascript-source", "public.executable public.script",
    "js jscript javascript mjs", "text/javascript",
    "JavaScript"},
  {"com.nikon.raw-image", "public.camera-raw-image",
    "nef", "image/x-nikon-nef",
    "Nikon raw image"},
  {"com.olympus.raw-image", "public.camera-raw-image",
    "orf ori", "image/x-olympus-orf",
    "Olympus raw image"},
  {"com.panasonic.rw2-raw-image", "public.camera-raw-image",
    "rw2", "image/x-panasonic-rw2",
    "Panasonic raw 2 image"},
  {"com.pixar.universal-scene-description", "public.3d-content public.data",
    "usd", "",
    "Universal Scene Description"},
  {"com.pixar.universal-scene-description-mobile", "com.pixar.universal-scene-description",
    "usdz", "model/vnd.usdz+zip",
    "Universal Scene Description Package"},
  {"com.pkware.zip-archive", "public.archive public.data",
    "", "",
    "PKZip archive"},
  {"com.rsa.pkcs-12", "public.data",
    "p12 pfx", "application/x-pkcs12",
    "personal information exchange (PKCS#12)"},
  {"com.sony.arw-raw-image", "public.camera-raw-image",
    "arw", "image/x-sony-arw",
    "Sony ARW raw image"},
  {"com.sun.java-source", "public.source-code",
    "java jav", "",
    "Java source code"},
  {"com.truevision.tga-image", "public.image",
    "tga", "image/targa image/tga application/tga",
    "TGA image"},
  {"net.daringfireball.markdown", "public.utf8-plain-text",
    "md markdown", "text/markdown",
    "Markdown"},
  {"org.7-zip.7-zip-archive", "public.archive public.data",
    "7z", "application/x-7z-compressed",
    "7-Zip archive"},
  {"org.gnu.gnu-tar-archive", "public.archive public.data",
    "gtar", "application/x-gtar",
    "GNU tar archive"},
  {"org.gnu.gnu-zip-archive", "public.archive public.data",
    "gz gzip", "application/x-gzip application/gzip",
    "GZip archive"},
  {"org.idpf.epub-container", "public.composite-content public.data",
    "epub", "application/epub+zip",
    "EPUB publication"},
  {"org.oasis-open.opendocument", "public.data",
    "", "",
    "OpenDocument"},
  {"org.oasis-open.opendocument.presentation", "org.oasis-open.opendocument public.composite-content public.presentation",
    "odp", "application/vnd.oasis.opendocument.presentation",
    "OpenDocument presentation"},
  {"org.oasis-open.opendocument.spreadsheet", "org.oasis-open.opendocument public.composite-content public.spreadsheet",
    "ods", "application/vnd.oasis.opendocument.spreadsheet",
    "OpenDocument spreadsheet"},
  {"org.oasis-open.opendocument.text", "org.oasis-open.opendocument public.composite-content",
    "odt", "application/vnd.oasis.opendocument.text",
    "OpenDocument text"},
  {"org.openxmlformats.openxml", "public.data",
    "", "",
    "Office Open XML"},
  {"org.openxmlformats.presentationml.presentation", "org.openxmlformats.openxml public.composite-content public.presentation",
    "pptx", "application/vnd.openxmlformats-officedocument.presentationml.presentation",
    "Office Open XML presentation"},
  {"org.openxmlformats.spreadsheetml.sheet", "org.openxmlformats.openxml public.composite-content public.spreadsheet",
    "xlsx", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
    "Office Open XML spreadsheet"},
  {"org.openxmlformats.wordprocessingml.document", "org.openxmlformats.openxml public.composite-content",
    "docx", "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
    "Office Open XML word processing document"},
  {"org.w3.woff", "public.font",
    "woff", "font/woff",
    "Web Open Font Format"},
  {"org.w3.woff2", "public.font",
    "woff2", "font/woff2",
    "Web Open Font Format 2"},
  {"org.webmproject.webm", "public.movie",
    "webm", "video/webm audio/webm",
    "WebM Media"},
  {"org.webmproject.webp", "public.image",
    "webp", "image/webp",
    "WebP Image"},
  {"org.xiph.flac", "public.audio",
    "flac", "audio/flac",
    "FLAC audio"},
  {"org.xiph.ogg-audio", "public.audio",
    "ogg oga opus", "audio/ogg",
    "Ogg Audio"},
  {"public.3d-content", "public.content",
    "", "",
    "3D Content"},
  {"public.aifc-audio", "public.audio",
    "aifc", "",
    "AIFF-C audio"},
  {"public.aiff-audio", "public.aifc-audio",
    "aiff aif", "audio/aiff audio/x-aiff",
    "AIFF audio"},
  {"public.archive", "",
    "", "",
    "file archive"},
  {"public.assembly-source", "public.source-code",
    "s", "",
    "assembly source code"},
  {"public.audio", "public.audiovisual-content",
    "", "",
    "Audio"},
  {"public.audiovisual-content", "public.content public.data",
    "", "",
    "Audiovisual Content"},
  {"public.avi", "public.movie",
    "avi vfw", "video/avi video/msvideo video/x-msvideo",
    "AVI movie"},
  {"public.avif", "public.heif-standard",
    "avif", "image/avif",
    "AV1 Image File Format"},
  {"public.bookmark", "",
    "", "",
    "Bookmark"},
  {"public.bzip2-archive", "public.archive public.data",
    "bz2 bz", "application/x-bzip2 application/x-bzip application/bzip2 application/bzip application/x-bz2",
    "Bzip2 archive"},
  {"public.c-header", "public.source-code",
    "h", "",
    "C header code"},
  {"public.c-plus-plus-header", "public.source-code",
    "hh hp hpp hxx h++ ipp", "",
    "C++ header code"},
  {"public.c-plus-plus-source", "public.source-code",
    "cp cpp c++ cc cxx", "",
    "C++ source code"},
  {"public.c-source", "public.source-code",
    "c", "",
    "C source code"},
  {"public.calendar-event", "",
    "", "",
    "calendar event"},
  {"public.camera-raw-image", "public.image",
    "", "",
    "camera raw image"},
  {"public.comma-separated-values-text", "public.delimited-values-text public.plain-text",
    "csv", "text/csv text/comma-separated-values",
    "comma-separated values"},
  {"public.composite-content", "public.content",
    "", "",
    "content"},
  {"public.contact", "",
    "", "",
    "contact information"},
  {"public.content", "",
    "", "",
    "content"},
  {"public.css", "public.text",
    "css", "text/css",
    "CSS"},
  {"public.data", "public.item",
    "", "",
    "data"},
  {"public.database", "",
    "", "",
    "database"},
  {"public.delimited-values-text", "public.text",
    "", "",
    "delimited text values"},
  {"public.directory", "public.item",
    "", "",
    "directory"},
  {"public.disk-image", "public.archive",
    "", "",
    "disk image"},
  {"public.email-message", "public.message",
    "", "",
    "email message"},
  {"public.executable", "",
    "", "",
    "executable"},
  {"public.file-url", "public.url",
    "", "",
    "file URL"},
  {"public.folder", "public.directory",
    "", "",
    "folder"},
  {"public.font", "public.data",
    "", "",
    "font"},
  {"public.geojson", "public.json",
    "geojson", "application/geo+json",
    "GeoJSON"},
  {"public.haptics-content", "",
    "", "",
    "Haptics content"},
  {"public.heic", "public.heif-standard",
    "heic", "image/heic",
    "HEIF Image"},
  {"public.heics", "public.heif-standard",
    "heics", "image/heic-sequence",
    "HEIF Image Sequence"},
  {"public.heif", "public.heif-standard",
    "heif hif", "image/heif",
    "HEIF Image"},
  {"public.heif-standard", "public.image",
    "", "",
    "HEIF Image"},
  {"public.html", "public.text",
    "html htm shtml shtm", "text/html",
    "HTML text"},
  {"public.image", "public.content public.data",
    "", "",
    "image"},
  {"public.iso-image", "com.apple.disk-image",
    "iso", "",
    "ISO Disk Image"},
  {"public.item", "",
    "", "",
    "item"},
  {"public.jpeg", "public.image",
    "jpeg jpg jpe", "image/jpeg image/jpg",
    "JPEG image"},
  {"public.jpeg-2000", "public.image",
    "jp2 jpf jpx j2k j2c", "image/jp2",
    "JPEG 2000 image"},
  {"public.jpeg-xl", "public.image",
    "jxl", "image/jxl",
    "JPEG XL"},
  {"public.json", "public.text",
    "json", "application/json",
    "JSON"},
  {"public.log", "public.item",
    "", "",
    "Log file"},
  {"public.m3u-playlist", "public.plain-text public.playlist",
    "m3u m3u8", "audio/mpegurl application/vnd.apple.mpegurl audio/x-mpegurl",
    "M3U Playlist"},
  {"public.make-source", "public.script",
    "make mak gmk mk", "",
    "Makefile"},
  {"public.message", "",
    "", "",
    "message"},
  {"public.midi-audio", "public.audio",
    "midi mid smf kar", "audio/midi audio/x-midi",
    "MIDI audio"},
  {"public.movie", "public.audiovisual-content",
    "", "",
    "movie"},
  {"public.mp3", "public.audio",
    "mp3 mpga", "audio/mpeg audio/mpeg3 audio/mpg audio/mp3 audio/x-mpeg audio/x-mpeg3 audio/x-mpg audio/x-mp3",
    "MP3 audio"},
  {"public.mpeg", "public.movie",
    "mpg mpeg mpe m75 m15", "video/mpeg video/mpg video/x-mpeg video/x-mpg",
    "MPEG movie"},
  {"public.mpeg-2-transport-stream", "public.movie",
    "ts", "",
    "MPEG-2 Transport Stream"},
  {"public.mpeg-2-video", "public.video",
    "m2v", "video/mpeg2 video/mpeg2-video",
    "MPEG-2 video"},
  {"public.mpeg-4", "public.movie",
    "mp4 mpg4", "video/mp4 video/mp4v-es",
    "MPEG-4 movie"},
  {"public.objective-c-plus-plus-source", "public.source-code",
    "mm", "",
    "Objective-C++ source code"},
  {"public.objective-c-source", "public.source-code",
    "m", "",
    "Objective-C source code"},
  {"public.opentype-collection-font", "public.opentype-font",
    "otc", "",
    "PostScript OpenType collection font"},
  {"public.opentype-font", "public.font",
    "otf", "font/otf",
    "PostScript OpenType font"},
  {"public.pbm", "public.image",
    "pbm pgm ppm pfm", "",
    "Portable Bitmap Format"},
  {"public.perl-script", "public.shell-script",
    "pl pm", "text/x-perl-script",
    "Perl script"},
  {"public.php-script", "public.shell-script",
    "php php3 php4 ph3 ph4 phtml", "text/php text/x-php-script application/php",
    "PHP script"},
  {"public.plain-text", "public.text",
    "txt text", "text/plain",
    "text"},
  {"public.playlist", "",
    "", "",
    "playlist"},
  {"public.png", "public.image",
    "png", "image/png",
    "PNG image"},
  {"public.presentation", "",
    "", "",
    "presentation"},
  {"public.python-script", "public.shell-script",
    "py", "text/x-python-script",
    "Python script"},
  {"public.radiance", "public.image",
    "pic hdr", "",
    "Radiance"},
  {"public.rtf", "public.text",
    "rtf", "text/rtf",
    "rich text (RTF)"},
  {"public.ruby-script", "public.shell-script",
    "rb rbw", "text/x-ruby-script",
    "Ruby script"},
  {"public.script", "public.source-code",
    "", "",
    "script"},
  {"public.shell-script", "public.script",
    "sh", "",
    "shell script"},
  {"public.source-code", "public.plain-text",
    "", "",
    "source code"},
  {"public.spreadsheet", "",
    "", "",
    "Spreadsheet"},
  {"public.stored-url", "",
    "", "",
    ""},
  {"public.svg-image", "public.image public.xml",
    "svg svgz", "image/svg+xml",
    "SVG image"},
  {"public.swift-source", "public.source-code",
    "swift", "",
    "Swift Source Code"},
  {"public.symlink", "com.apple.resolvable public.item",
    "", "",
    "symbolic link"},
  {"public.tab-separated-values-text", "public.delimited-values-text public.plain-text",
    "tsv", "text/tab-separated-values",
    "tab-separated values"},
  {"public.tar-archive", "org.gnu.gnu-tar-archive",
    "tar", "application/x-tar application/tar",
    "tar archive"},
  {"public.text", "public.content public.data",
    "", "",
    "text"},
  {"public.tiff", "public.image",
    "tiff tif", "image/tiff",
    "TIFF image"},
  {"public.to-do-item", "",
    "", "",
    "to-do item"},
  {"public.truetype-collection-font", "public.truetype-font",
    "ttc", "",
    "TrueType collection font"},
  {"public.truetype-font", "public.font",
    "", "",
    "TrueType font"},
  {"public.truetype-ttf-font", "public.truetype-font",
    "ttf", "font/ttf",
    "TrueType OpenType font"},
  {"public.unix-executable", "com.apple.application-icon public.data public.executable",
    "", "",
    "Unix executable"},
  {"public.url", "public.data",
    "", "",
    "URL"},
  {"public.utf16-external-plain-text", "public.plain-text",
    "", "",
    "text"},
  {"public.utf16-plain-text", "public.plain-text",
    "", "",
    "text"},
  {"public.utf8-plain-text", "public.plain-text",
    "", "",
    "text"},
  {"public.utf8-tab-separated-values-text", "public.tab-separated-values-text public.utf8-plain-text",
    "", "",
    "tab-separated values"},
  {"public.vcard", "public.contact public.text",
    "vcf vcard", "text/vcard text/directory text/x-vcard",
    "electronic business card"},
  {"public.video", "public.movie",
    "", "",
    "video"},
  {"public.volume", "public.folder",
    "", "",
    "volume"},
  {"public.x509-certificate", "public.data",
    "cer der crt pem", "application/x-x509-ca-cert",
    "certificate (X.509)"},
  {"public.xml", "public.text",
    "xml", "application/xml text/xml",
    "XML text"},
  {"public.yaml", "public.text",
    "yml yaml", "application/x-yaml",
    "YAML"},
  {"public.zip-archive", "com.pkware.zip-archive",
    "zip", "application/zip application/x-zip-compressed",
    "Zip archive"},
  {"com.apple.binary-property-list", "com.apple.property-list",
    "plist", "",
    "binary property list"},
  {"com.apple.xml-property-list", "com.apple.property-list public.xml",
    "plist", "",
    "XML property list"},
  {"public.mpeg-4-audio", "public.audio",
    "mp4 mpg4", "audio/mp4 audio/mp4a-latm",
    "MPEG-4 audio"},
};

static NSMutableDictionary *typesByIdentifier = nil;
static NSMutableArray *allTypes = nil;

/* Info.plist has a string where there is only one. */
static NSArray *
listOfStrings(id value)
{
  if ([value isKindOfClass: [NSArray class]])
    {
      return value;
    }
  if ([value isKindOfClass: [NSString class]] && [value length] > 0)
    {
      return [NSArray arrayWithObject: value];
    }
  return [NSArray array];
}

static NSArray *
listOfWords(const char *words)
{
  return *words == '\0' ? [NSArray array]
    : [[NSString stringWithUTF8String: words]
        componentsSeparatedByString: @" "];
}

@interface UTType (GNUstepPrivate)
+ (NSArray *) _filenameExtensionsForTypes: (NSArray *)types;
- (id) _initWithIdentifier: (NSString *)identifier
                   parents: (NSArray *)parents
                extensions: (NSArray *)extensions
                 mimeTypes: (NSArray *)mimeTypes
               description: (NSString *)description
                  declared: (BOOL)declared;
@end

@implementation UTType

+ (void) _addDeclarations: (id)declarations
{
  NSEnumerator *enumerator;
  NSDictionary *declaration;

  if ([declarations isKindOfClass: [NSArray class]] == NO)
    {
      return;
    }
  enumerator = [declarations objectEnumerator];
  while ((declaration = [enumerator nextObject]) != nil)
    {
      NSString *identifier = [declaration objectForKey: @"UTTypeIdentifier"];
      NSDictionary *tags
        = [declaration objectForKey: @"UTTypeTagSpecification"];
      UTType *type;

      if ([identifier length] == 0
        || [typesByIdentifier objectForKey: identifier] != nil)
        {
          continue;
        }
      type = [[self alloc]
        _initWithIdentifier: identifier
                    parents: listOfStrings([declaration
                               objectForKey: @"UTTypeConformsTo"])
                 extensions: listOfStrings([tags
                               objectForKey: UTTagClassFilenameExtension])
                  mimeTypes: listOfStrings([tags
                               objectForKey: UTTagClassMIMEType])
                description: [declaration objectForKey: @"UTTypeDescription"]
                   declared: YES];
      [typesByIdentifier setObject: type forKey: identifier];
      [allTypes addObject: type];
      RELEASE(type);
    }
}

+ (void) initialize
{
  if (self == [UTType class])
    {
      NSDictionary *info = [[NSBundle mainBundle] infoDictionary];
      NSUInteger i;

      typesByIdentifier = [NSMutableDictionary new];
      allTypes = [NSMutableArray new];

      [self _addDeclarations:
        [info objectForKey: @"UTExportedTypeDeclarations"]];
      for (i = 0; i < sizeof(knownTypes) / sizeof(knownTypes[0]); i++)
        {
          const char * const *known = knownTypes[i];
          NSString *identifier = [NSString stringWithUTF8String: known[0]];
          UTType *type;

          if ([typesByIdentifier objectForKey: identifier] != nil)
            {
              continue;
            }
          type = [[self alloc]
            _initWithIdentifier: identifier
                        parents: listOfWords(known[1])
                     extensions: listOfWords(known[2])
                      mimeTypes: listOfWords(known[3])
                    description: [NSString stringWithUTF8String: known[4]]
                       declared: YES];
          [typesByIdentifier setObject: type forKey: identifier];
          [allTypes addObject: type];
          RELEASE(type);
        }
      [self _addDeclarations:
        [info objectForKey: @"UTImportedTypeDeclarations"]];
    }
}

+ (instancetype) typeWithIdentifier: (NSString *)identifier
{
  if (identifier == nil)
    {
      return nil;
    }
  if ([identifier hasPrefix: DYNAMIC_PREFIX])
    {
      return [self typeWithFilenameExtension:
        [identifier substringFromIndex: [DYNAMIC_PREFIX length]]];
    }
  return [typesByIdentifier objectForKey: identifier];
}

+ (instancetype) typeWithFilenameExtension: (NSString *)extension
{
  return [self typeWithFilenameExtension: extension conformingToType: nil];
}

+ (instancetype) typeWithFilenameExtension: (NSString *)extension
                          conformingToType: (UTType *)supertype
{
  UTType *type = [self typeWithTag: extension
                          tagClass: UTTagClassFilenameExtension
                  conformingToType: supertype];

  if (type != nil || [extension length] == 0)
    {
      return type;
    }
  return AUTORELEASE([[self alloc]
    _initWithIdentifier: [DYNAMIC_PREFIX stringByAppendingString: extension]
                parents: [NSArray arrayWithObject: supertype != nil
                           ? [supertype identifier] : @"public.data"]
             extensions: [NSArray arrayWithObject: extension]
              mimeTypes: [NSArray array]
            description: nil
               declared: NO]);
}

+ (instancetype) typeWithMIMEType: (NSString *)mimeType
{
  return [self typeWithMIMEType: mimeType conformingToType: nil];
}

+ (instancetype) typeWithMIMEType: (NSString *)mimeType
                 conformingToType: (UTType *)supertype
{
  return [self typeWithTag: mimeType
                  tagClass: UTTagClassMIMEType
          conformingToType: supertype];
}

+ (instancetype) typeWithTag: (NSString *)tag
                    tagClass: (NSString *)tagClass
            conformingToType: (UTType *)supertype
{
  return [[self typesWithTag: tag
                    tagClass: tagClass
            conformingToType: supertype] firstObject];
}

+ (NSArray *) typesWithTag: (NSString *)tag
                  tagClass: (NSString *)tagClass
          conformingToType: (UTType *)supertype
{
  NSMutableArray *types = [NSMutableArray array];
  NSEnumerator *enumerator = [allTypes objectEnumerator];
  UTType *type;

  tag = [tag lowercaseString];
  while (tag != nil && (type = [enumerator nextObject]) != nil)
    {
      if ([[[type tags] objectForKey: tagClass] containsObject: tag]
        && (supertype == nil || [type conformsToType: supertype]))
        {
          [types addObject: type];
        }
    }
  return types;
}

+ (instancetype) exportedTypeWithIdentifier: (NSString *)identifier
{
  return [self exportedTypeWithIdentifier: identifier conformingToType: nil];
}

+ (instancetype) exportedTypeWithIdentifier: (NSString *)identifier
                           conformingToType: (UTType *)parentType
{
  UTType *type = [self typeWithIdentifier: identifier];

  if (type != nil || identifier == nil)
    {
      return type;
    }
  return AUTORELEASE([[self alloc]
    _initWithIdentifier: identifier
                parents: [NSArray arrayWithObject: parentType != nil
                           ? [parentType identifier] : @"public.data"]
             extensions: [NSArray array]
              mimeTypes: [NSArray array]
            description: nil
               declared: NO]);
}

+ (instancetype) importedTypeWithIdentifier: (NSString *)identifier
{
  return [self exportedTypeWithIdentifier: identifier conformingToType: nil];
}

+ (instancetype) importedTypeWithIdentifier: (NSString *)identifier
                           conformingToType: (UTType *)parentType
{
  return [self exportedTypeWithIdentifier: identifier
                         conformingToType: parentType];
}

- (void) dealloc
{
  RELEASE(_identifier);
  RELEASE(_parents);
  RELEASE(_tags);
  RELEASE(_localizedDescription);
  [super dealloc];
}

- (NSString *) identifier
{
  return _identifier;
}

- (NSString *) preferredFilenameExtension
{
  return [[_tags objectForKey: UTTagClassFilenameExtension] firstObject];
}

- (NSString *) preferredMIMEType
{
  return [[_tags objectForKey: UTTagClassMIMEType] firstObject];
}

- (NSString *) localizedDescription
{
  return _localizedDescription;
}

- (NSDictionary *) tags
{
  return _tags;
}

- (void) _addSupertypesTo: (NSMutableSet *)types
{
  NSEnumerator *enumerator = [_parents objectEnumerator];
  NSString *identifier;

  while ((identifier = [enumerator nextObject]) != nil)
    {
      UTType *parent = [typesByIdentifier objectForKey: identifier];

      if (parent != nil && [types containsObject: parent] == NO)
        {
          [types addObject: parent];
          [parent _addSupertypesTo: types];
        }
    }
}

- (NSSet *) supertypes
{
  NSMutableSet *types = [NSMutableSet set];

  [self _addSupertypesTo: types];
  return types;
}

- (BOOL) conformsToType: (UTType *)type
{
  return [self isEqual: type] || [self isSubtypeOfType: type];
}

- (BOOL) isSubtypeOfType: (UTType *)type
{
  return type != nil && [[self supertypes] containsObject: type];
}

- (BOOL) isSupertypeOfType: (UTType *)type
{
  return [type isSubtypeOfType: self];
}

- (BOOL) isDynamic
{
  return [_identifier hasPrefix: DYNAMIC_PREFIX];
}

- (BOOL) isDeclared
{
  return _declared;
}

- (BOOL) isPublicType
{
  return [_identifier hasPrefix: @"public."];
}

- (NSUInteger) hash
{
  return [_identifier hash];
}

- (BOOL) isEqual: (id)other
{
  return other == self || ([other isKindOfClass: [UTType class]]
    && [[other identifier] isEqualToString: _identifier]);
}

- (NSString *) description
{
  return _identifier;
}

- (id) copyWithZone: (NSZone *)zone
{
  return RETAIN(self);
}

+ (BOOL) supportsSecureCoding
{
  return YES;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  if ([coder allowsKeyedCoding])
    {
      [coder encodeObject: _identifier forKey: @"identifier"];
    }
  else
    {
      [coder encodeObject: _identifier];
    }
}

- (id) initWithCoder: (NSCoder *)coder
{
  NSString *identifier = [coder allowsKeyedCoding]
    ? [coder decodeObjectForKey: @"identifier"] : [coder decodeObject];

  RELEASE(self);
  return RETAIN([UTType exportedTypeWithIdentifier: identifier]);
}

@end

@implementation UTType (GNUstepPrivate)

/* The extensions of files that a panel allows for these types, first those of
   the types themselves, or nil for all files.  Panels compare them literally,
   so each one is there in upper case as well. */
+ (NSArray *) _filenameExtensionsForTypes: (NSArray *)types
{
  NSMutableArray *extensions = [NSMutableArray array];
  NSMutableArray *result;
  NSSet *wanted;
  NSEnumerator *enumerator;
  NSString *extension;
  UTType *type;

  enumerator = [types objectEnumerator];
  while ((type = [enumerator nextObject]) != nil)
    {
      if ([UTTypeData conformsToType: type])
        {
          return nil;
        }
      [extensions addObjectsFromArray:
        [[type tags] objectForKey: UTTagClassFilenameExtension]];
    }

  wanted = [NSSet setWithArray: types];
  enumerator = [allTypes objectEnumerator];
  while ((type = [enumerator nextObject]) != nil)
    {
      if ([wanted intersectsSet: [type supertypes]])
        {
          [extensions addObjectsFromArray:
            [[type tags] objectForKey: UTTagClassFilenameExtension]];
        }
    }

  result = [NSMutableArray array];
  enumerator = [extensions objectEnumerator];
  while ((extension = [enumerator nextObject]) != nil)
    {
      if ([result containsObject: extension] == NO)
        {
          [result addObject: extension];
          if ([result containsObject: [extension uppercaseString]] == NO)
            {
              [result addObject: [extension uppercaseString]];
            }
        }
    }
  return [result count] > 0 ? result : nil;
}

- (id) _initWithIdentifier: (NSString *)identifier
                   parents: (NSArray *)parents
                extensions: (NSArray *)extensions
                 mimeTypes: (NSArray *)mimeTypes
               description: (NSString *)description
                  declared: (BOOL)declared
{
  self = [super init];
  if (self != nil)
    {
      NSMutableDictionary *tags = [NSMutableDictionary dictionary];

      if ([extensions count] > 0)
        {
          [tags setObject: extensions forKey: UTTagClassFilenameExtension];
        }
      if ([mimeTypes count] > 0)
        {
          [tags setObject: mimeTypes forKey: UTTagClassMIMEType];
        }
      ASSIGNCOPY(_identifier, identifier);
      ASSIGNCOPY(_parents, parents);
      ASSIGNCOPY(_tags, tags);
      ASSIGNCOPY(_localizedDescription, description);
      _declared = declared;
    }
  return self;
}

@end

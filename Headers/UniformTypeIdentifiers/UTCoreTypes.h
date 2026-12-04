/*
   UTCoreTypes.h

   The types that have a name of their own.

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

#ifndef _GNUstep_H_UTCoreTypes
#define _GNUstep_H_UTCoreTypes

#import <UniformTypeIdentifiers/UTType.h>

#define UTTypeItem \
  [UTType typeWithIdentifier: @"public.item"]
#define UTTypeContent \
  [UTType typeWithIdentifier: @"public.content"]
#define UTTypeCompositeContent \
  [UTType typeWithIdentifier: @"public.composite-content"]
#define UTTypeDiskImage \
  [UTType typeWithIdentifier: @"public.disk-image"]
#define UTTypeData \
  [UTType typeWithIdentifier: @"public.data"]
#define UTTypeDirectory \
  [UTType typeWithIdentifier: @"public.directory"]
#define UTTypeResolvable \
  [UTType typeWithIdentifier: @"com.apple.resolvable"]
#define UTTypeSymbolicLink \
  [UTType typeWithIdentifier: @"public.symlink"]
#define UTTypeExecutable \
  [UTType typeWithIdentifier: @"public.executable"]
#define UTTypeMountPoint \
  [UTType typeWithIdentifier: @"com.apple.mount-point"]
#define UTTypeAliasFile \
  [UTType typeWithIdentifier: @"com.apple.alias-file"]
#define UTTypeURLBookmarkData \
  [UTType typeWithIdentifier: @"com.apple.bookmark"]
#define UTTypeURL \
  [UTType typeWithIdentifier: @"public.url"]
#define UTTypeFileURL \
  [UTType typeWithIdentifier: @"public.file-url"]
#define UTTypeText \
  [UTType typeWithIdentifier: @"public.text"]
#define UTTypePlainText \
  [UTType typeWithIdentifier: @"public.plain-text"]
#define UTTypeUTF8PlainText \
  [UTType typeWithIdentifier: @"public.utf8-plain-text"]
#define UTTypeUTF16ExternalPlainText \
  [UTType typeWithIdentifier: @"public.utf16-external-plain-text"]
#define UTTypeUTF16PlainText \
  [UTType typeWithIdentifier: @"public.utf16-plain-text"]
#define UTTypeDelimitedText \
  [UTType typeWithIdentifier: @"public.delimited-values-text"]
#define UTTypeCommaSeparatedText \
  [UTType typeWithIdentifier: @"public.comma-separated-values-text"]
#define UTTypeTabSeparatedText \
  [UTType typeWithIdentifier: @"public.tab-separated-values-text"]
#define UTTypeUTF8TabSeparatedText \
  [UTType typeWithIdentifier: @"public.utf8-tab-separated-values-text"]
#define UTTypeRTF \
  [UTType typeWithIdentifier: @"public.rtf"]
#define UTTypeHTML \
  [UTType typeWithIdentifier: @"public.html"]
#define UTTypeXML \
  [UTType typeWithIdentifier: @"public.xml"]
#define UTTypeYAML \
  [UTType typeWithIdentifier: @"public.yaml"]
#define UTTypeCSS \
  [UTType typeWithIdentifier: @"public.css"]
#define UTTypeSourceCode \
  [UTType typeWithIdentifier: @"public.source-code"]
#define UTTypeAssemblyLanguageSource \
  [UTType typeWithIdentifier: @"public.assembly-source"]
#define UTTypeCSource \
  [UTType typeWithIdentifier: @"public.c-source"]
#define UTTypeObjectiveCSource \
  [UTType typeWithIdentifier: @"public.objective-c-source"]
#define UTTypeSwiftSource \
  [UTType typeWithIdentifier: @"public.swift-source"]
#define UTTypeCPlusPlusSource \
  [UTType typeWithIdentifier: @"public.c-plus-plus-source"]
#define UTTypeObjectiveCPlusPlusSource \
  [UTType typeWithIdentifier: @"public.objective-c-plus-plus-source"]
#define UTTypeCHeader \
  [UTType typeWithIdentifier: @"public.c-header"]
#define UTTypeCPlusPlusHeader \
  [UTType typeWithIdentifier: @"public.c-plus-plus-header"]
#define UTTypeScript \
  [UTType typeWithIdentifier: @"public.script"]
#define UTTypeAppleScript \
  [UTType typeWithIdentifier: @"com.apple.applescript.text"]
#define UTTypeOSAScript \
  [UTType typeWithIdentifier: @"com.apple.applescript.script"]
#define UTTypeOSAScriptBundle \
  [UTType typeWithIdentifier: @"com.apple.applescript.script-bundle"]
#define UTTypeJavaScript \
  [UTType typeWithIdentifier: @"com.netscape.javascript-source"]
#define UTTypeShellScript \
  [UTType typeWithIdentifier: @"public.shell-script"]
#define UTTypePerlScript \
  [UTType typeWithIdentifier: @"public.perl-script"]
#define UTTypePythonScript \
  [UTType typeWithIdentifier: @"public.python-script"]
#define UTTypeRubyScript \
  [UTType typeWithIdentifier: @"public.ruby-script"]
#define UTTypePHPScript \
  [UTType typeWithIdentifier: @"public.php-script"]
#define UTTypeMakefile \
  [UTType typeWithIdentifier: @"public.make-source"]
#define UTTypeJSON \
  [UTType typeWithIdentifier: @"public.json"]
#define UTTypeMarkdown \
  [UTType typeWithIdentifier: @"net.daringfireball.markdown"]
#define UTTypePropertyList \
  [UTType typeWithIdentifier: @"com.apple.property-list"]
#define UTTypeXMLPropertyList \
  [UTType typeWithIdentifier: @"com.apple.xml-property-list"]
#define UTTypeBinaryPropertyList \
  [UTType typeWithIdentifier: @"com.apple.binary-property-list"]
#define UTTypePDF \
  [UTType typeWithIdentifier: @"com.adobe.pdf"]
#define UTTypeRTFD \
  [UTType typeWithIdentifier: @"com.apple.rtfd"]
#define UTTypeFlatRTFD \
  [UTType typeWithIdentifier: @"com.apple.flat-rtfd"]
#define UTTypeWebArchive \
  [UTType typeWithIdentifier: @"com.apple.webarchive"]
#define UTTypeImage \
  [UTType typeWithIdentifier: @"public.image"]
#define UTTypeJPEG \
  [UTType typeWithIdentifier: @"public.jpeg"]
#define UTTypeTIFF \
  [UTType typeWithIdentifier: @"public.tiff"]
#define UTTypeGIF \
  [UTType typeWithIdentifier: @"com.compuserve.gif"]
#define UTTypePNG \
  [UTType typeWithIdentifier: @"public.png"]
#define UTTypeICNS \
  [UTType typeWithIdentifier: @"com.apple.icns"]
#define UTTypeBMP \
  [UTType typeWithIdentifier: @"com.microsoft.bmp"]
#define UTTypeICO \
  [UTType typeWithIdentifier: @"com.microsoft.ico"]
#define UTTypeRAWImage \
  [UTType typeWithIdentifier: @"public.camera-raw-image"]
#define UTTypeSVG \
  [UTType typeWithIdentifier: @"public.svg-image"]
#define UTTypeLivePhoto \
  [UTType typeWithIdentifier: @"com.apple.live-photo"]
#define UTTypeHEIF \
  [UTType typeWithIdentifier: @"public.heif"]
#define UTTypeHEIC \
  [UTType typeWithIdentifier: @"public.heic"]
#define UTTypeHEICS \
  [UTType typeWithIdentifier: @"public.heics"]
#define UTTypeWebP \
  [UTType typeWithIdentifier: @"org.webmproject.webp"]
#define UTTypeEXR \
  [UTType typeWithIdentifier: @"com.ilm.openexr-image"]
#define UTTypeDNG \
  [UTType typeWithIdentifier: @"com.adobe.raw-image"]
#define UTTypeJPEGXL \
  [UTType typeWithIdentifier: @"public.jpeg-xl"]
#define UTType3DContent \
  [UTType typeWithIdentifier: @"public.3d-content"]
#define UTTypeUSD \
  [UTType typeWithIdentifier: @"com.pixar.universal-scene-description"]
#define UTTypeUSDZ \
  [UTType typeWithIdentifier: @"com.pixar.universal-scene-description-mobile"]
#define UTTypeRealityFile \
  [UTType typeWithIdentifier: @"com.apple.reality"]
#define UTTypeSceneKitScene \
  [UTType typeWithIdentifier: @"com.apple.scenekit.scene"]
#define UTTypeARReferenceObject \
  [UTType typeWithIdentifier: @"com.apple.arobject"]
#define UTTypeAudiovisualContent \
  [UTType typeWithIdentifier: @"public.audiovisual-content"]
#define UTTypeMovie \
  [UTType typeWithIdentifier: @"public.movie"]
#define UTTypeVideo \
  [UTType typeWithIdentifier: @"public.video"]
#define UTTypeAudio \
  [UTType typeWithIdentifier: @"public.audio"]
#define UTTypeQuickTimeMovie \
  [UTType typeWithIdentifier: @"com.apple.quicktime-movie"]
#define UTTypeMPEG \
  [UTType typeWithIdentifier: @"public.mpeg"]
#define UTTypeMPEG2Video \
  [UTType typeWithIdentifier: @"public.mpeg-2-video"]
#define UTTypeMPEG2TransportStream \
  [UTType typeWithIdentifier: @"public.mpeg-2-transport-stream"]
#define UTTypeMP3 \
  [UTType typeWithIdentifier: @"public.mp3"]
#define UTTypeMPEG4Movie \
  [UTType typeWithIdentifier: @"public.mpeg-4"]
#define UTTypeMPEG4Audio \
  [UTType typeWithIdentifier: @"public.mpeg-4-audio"]
#define UTTypeAppleProtectedMPEG4Audio \
  [UTType typeWithIdentifier: @"com.apple.protected-mpeg-4-audio"]
#define UTTypeAppleProtectedMPEG4Video \
  [UTType typeWithIdentifier: @"com.apple.protected-mpeg-4-video"]
#define UTTypeAVI \
  [UTType typeWithIdentifier: @"public.avi"]
#define UTTypeAIFF \
  [UTType typeWithIdentifier: @"public.aiff-audio"]
#define UTTypeWAV \
  [UTType typeWithIdentifier: @"com.microsoft.waveform-audio"]
#define UTTypeMIDI \
  [UTType typeWithIdentifier: @"public.midi-audio"]
#define UTTypePlaylist \
  [UTType typeWithIdentifier: @"public.playlist"]
#define UTTypeM3UPlaylist \
  [UTType typeWithIdentifier: @"public.m3u-playlist"]
#define UTTypeFolder \
  [UTType typeWithIdentifier: @"public.folder"]
#define UTTypeVolume \
  [UTType typeWithIdentifier: @"public.volume"]
#define UTTypePackage \
  [UTType typeWithIdentifier: @"com.apple.package"]
#define UTTypeBundle \
  [UTType typeWithIdentifier: @"com.apple.bundle"]
#define UTTypePluginBundle \
  [UTType typeWithIdentifier: @"com.apple.plugin"]
#define UTTypeSpotlightImporter \
  [UTType typeWithIdentifier: @"com.apple.metadata-importer"]
#define UTTypeQuickLookGenerator \
  [UTType typeWithIdentifier: @"com.apple.quicklook-generator"]
#define UTTypeXPCService \
  [UTType typeWithIdentifier: @"com.apple.xpc-service"]
#define UTTypeFramework \
  [UTType typeWithIdentifier: @"com.apple.framework"]
#define UTTypeApplication \
  [UTType typeWithIdentifier: @"com.apple.application"]
#define UTTypeApplicationBundle \
  [UTType typeWithIdentifier: @"com.apple.application-bundle"]
#define UTTypeApplicationExtension \
  [UTType typeWithIdentifier: @"com.apple.application-and-system-extension"]
#define UTTypeUnixExecutable \
  [UTType typeWithIdentifier: @"public.unix-executable"]
#define UTTypeEXE \
  [UTType typeWithIdentifier: @"com.microsoft.windows-executable"]
#define UTTypeSystemPreferencesPane \
  [UTType typeWithIdentifier: @"com.apple.systempreference.prefpane"]
#define UTTypeArchive \
  [UTType typeWithIdentifier: @"public.archive"]
#define UTTypeGZIP \
  [UTType typeWithIdentifier: @"org.gnu.gnu-zip-archive"]
#define UTTypeBZ2 \
  [UTType typeWithIdentifier: @"public.bzip2-archive"]
#define UTTypeZIP \
  [UTType typeWithIdentifier: @"public.zip-archive"]
#define UTTypeAppleArchive \
  [UTType typeWithIdentifier: @"com.apple.archive"]
#define UTTypeTarArchive \
  [UTType typeWithIdentifier: @"public.tar-archive"]
#define UTTypeSpreadsheet \
  [UTType typeWithIdentifier: @"public.spreadsheet"]
#define UTTypePresentation \
  [UTType typeWithIdentifier: @"public.presentation"]
#define UTTypeDatabase \
  [UTType typeWithIdentifier: @"public.database"]
#define UTTypeMessage \
  [UTType typeWithIdentifier: @"public.message"]
#define UTTypeContact \
  [UTType typeWithIdentifier: @"public.contact"]
#define UTTypeVCard \
  [UTType typeWithIdentifier: @"public.vcard"]
#define UTTypeToDoItem \
  [UTType typeWithIdentifier: @"public.to-do-item"]
#define UTTypeCalendarEvent \
  [UTType typeWithIdentifier: @"public.calendar-event"]
#define UTTypeEmailMessage \
  [UTType typeWithIdentifier: @"public.email-message"]
#define UTTypeInternetLocation \
  [UTType typeWithIdentifier: @"com.apple.internet-location"]
#define UTTypeInternetShortcut \
  [UTType typeWithIdentifier: @"com.microsoft.internet-shortcut"]
#define UTTypeFont \
  [UTType typeWithIdentifier: @"public.font"]
#define UTTypeBookmark \
  [UTType typeWithIdentifier: @"public.bookmark"]
#define UTTypePKCS12 \
  [UTType typeWithIdentifier: @"com.rsa.pkcs-12"]
#define UTTypeX509Certificate \
  [UTType typeWithIdentifier: @"public.x509-certificate"]
#define UTTypeEPUB \
  [UTType typeWithIdentifier: @"org.idpf.epub-container"]
#define UTTypeLog \
  [UTType typeWithIdentifier: @"public.log"]
#define UTTypeAHAP \
  [UTType typeWithIdentifier: @"com.apple.haptics.ahap"]
#define UTTypeGeoJSON \
  [UTType typeWithIdentifier: @"public.geojson"]
#define UTTypeLinkPresentationMetadata \
  [UTType typeWithIdentifier: @"com.apple.linkpresentation.metadata"]

#endif /* _GNUstep_H_UTCoreTypes */

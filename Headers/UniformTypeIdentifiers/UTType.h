/*
   UTType.h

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

#ifndef _GNUstep_H_UTType
#define _GNUstep_H_UTType

#import <AppKit/AppKitDefines.h>
#import <Foundation/NSObject.h>

@class NSArray;
@class NSDictionary;
@class NSSet;
@class NSString;

#define UTTagClassFilenameExtension @"public.filename-extension"
#define UTTagClassMIMEType @"public.mime-type"

/**
 * A type of file or data, such as public.png.  Types conform to more general
 * ones, public.png to public.image for example.  There are the usual types, and
 * those that the application declares in its Info.plist with
 * UTExportedTypeDeclarations and UTImportedTypeDeclarations.
 */
APPKIT_EXPORT_CLASS
@interface UTType : NSObject <NSCopying, NSSecureCoding>
{
  NSString *_identifier;
  NSArray *_parents;
  NSDictionary *_tags;
  NSString *_localizedDescription;
  BOOL _declared;
}

/** Returns the type with that identifier, or nil if it isn't known. */
+ (instancetype) typeWithIdentifier: (NSString *)identifier;

/**
 * Returns the type of files with that extension.  For an unknown extension that
 * is a dynamic type, which only knows its extension.
 */
+ (instancetype) typeWithFilenameExtension: (NSString *)extension;
+ (instancetype) typeWithFilenameExtension: (NSString *)extension
                          conformingToType: (UTType *)supertype;

/** Returns the type for that MIME type, or nil if it isn't known. */
+ (instancetype) typeWithMIMEType: (NSString *)mimeType;
+ (instancetype) typeWithMIMEType: (NSString *)mimeType
                 conformingToType: (UTType *)supertype;

/** Returns the first of +typesWithTag:tagClass:conformingToType:. */
+ (instancetype) typeWithTag: (NSString *)tag
                    tagClass: (NSString *)tagClass
            conformingToType: (UTType *)supertype;

/**
 * Returns the types that have the filename extension or MIME type.  The tag
 * class says which of them the tag is.
 */
+ (NSArray *) typesWithTag: (NSString *)tag
                  tagClass: (NSString *)tagClass
          conformingToType: (UTType *)supertype;

/**
 * These return a type that the application declares.  Without a declaration
 * they return one that only has the identifier.
 */
+ (instancetype) exportedTypeWithIdentifier: (NSString *)identifier;
+ (instancetype) exportedTypeWithIdentifier: (NSString *)identifier
                           conformingToType: (UTType *)parentType;
+ (instancetype) importedTypeWithIdentifier: (NSString *)identifier;
+ (instancetype) importedTypeWithIdentifier: (NSString *)identifier
                           conformingToType: (UTType *)parentType;

#if GS_HAS_DECLARED_PROPERTIES
@property (readonly, copy) NSString *identifier;
@property (readonly, copy) NSString *preferredFilenameExtension;
@property (readonly, copy) NSString *preferredMIMEType;
@property (readonly, copy) NSString *localizedDescription;
/** The filename extensions and MIME types, by tag class. */
@property (readonly, copy) GS_GENERIC_CLASS(NSDictionary, NSString *,
  GS_GENERIC_CLASS(NSArray, NSString *) *) *tags;
@property (readonly, copy) GS_GENERIC_CLASS(NSSet, UTType *) *supertypes;
#else
- (NSString *) identifier;
- (NSString *) preferredFilenameExtension;
- (NSString *) preferredMIMEType;
- (NSString *) localizedDescription;
- (NSDictionary *) tags;
- (NSSet *) supertypes;
#endif

/** Returns YES for the type itself too. */
- (BOOL) conformsToType: (UTType *)type;
- (BOOL) isSubtypeOfType: (UTType *)type;
- (BOOL) isSupertypeOfType: (UTType *)type;

#if GS_HAS_DECLARED_PROPERTIES
@property (readonly, getter=isDynamic) BOOL dynamic;
@property (readonly, getter=isDeclared) BOOL declared;
@property (readonly, getter=isPublicType) BOOL publicType;
#else
- (BOOL) isDynamic;
- (BOOL) isDeclared;
- (BOOL) isPublicType;
#endif

@end

#endif /* _GNUstep_H_UTType */

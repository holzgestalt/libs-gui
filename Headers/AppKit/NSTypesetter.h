/*
   NSTypesetter.h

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

#ifndef _GNUstep_H_NSTypesetter
#define _GNUstep_H_NSTypesetter

#import <GNUstepGUI/GSTypesetter.h>

/* GNUstep's typesetters are GSTypesetters. They have only some of the
   methods of NSTypesetter. A macro rather than @compatibility_alias:
   clang emits an alias, with a reference to GSTypesetter, in every file
   that sees one, so tools that include AppKit headers without linking
   gnustep-gui would fail to link. GSTypesetter.m registers the alias
   for the runtime. */
#define NSTypesetter GSTypesetter

#endif

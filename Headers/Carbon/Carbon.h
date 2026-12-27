/*
   Carbon.h

   The virtual key codes of Apple's Carbon framework.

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

/* Code written for macOS includes <Carbon/Carbon.h> to compare
 * -[NSEvent keyCode] with the kVK_ constants.  This header has the same
 * names with the numbers that GNUstep reports, so that code builds and
 * works unchanged.  Nothing else of Carbon is here.
 *
 * The numbers differ from the Mac's and between platforms: don't store them
 * in documents or defaults that are used on more than one.
 *
 * kVK_Command, kVK_Option and kVK_Control are the keys in those places: the
 * Windows or Super key, Alt and Ctrl.  Which modifier flag a key sets depends
 * on the user's settings, see -[NSEvent modifierFlags].
 *
 * It also has the type codes of the icons macOS code asks NSWorkspace for,
 * as in [workspace iconForFileType: NSFileTypeForHFSTypeCode(kGenericFolderIcon)].
 */

#if defined(__APPLE__)
#include_next <Carbon/Carbon.h>
#else

#ifndef _GNUstep_H_CARBON
#define _GNUstep_H_CARBON

#if defined(_WIN32)

/* Windows' virtual key codes (VK_...).  Those of letters and punctuation
 * follow the keyboard layout.  Codes above 0xFF are never reported.  They
 * stand for keys that Windows reports with the code of another key (the
 * keypad's Enter is kVK_Return), so that every constant has its own value
 * and can be a case of the same switch.  Windows also reports the right
 * Shift, Control and Alt keys with the codes of the left ones.
 */
enum {
  kVK_ANSI_A               = 0x41,
  kVK_ANSI_B               = 0x42,
  kVK_ANSI_C               = 0x43,
  kVK_ANSI_D               = 0x44,
  kVK_ANSI_E               = 0x45,
  kVK_ANSI_F               = 0x46,
  kVK_ANSI_G               = 0x47,
  kVK_ANSI_H               = 0x48,
  kVK_ANSI_I               = 0x49,
  kVK_ANSI_J               = 0x4A,
  kVK_ANSI_K               = 0x4B,
  kVK_ANSI_L               = 0x4C,
  kVK_ANSI_M               = 0x4D,
  kVK_ANSI_N               = 0x4E,
  kVK_ANSI_O               = 0x4F,
  kVK_ANSI_P               = 0x50,
  kVK_ANSI_Q               = 0x51,
  kVK_ANSI_R               = 0x52,
  kVK_ANSI_S               = 0x53,
  kVK_ANSI_T               = 0x54,
  kVK_ANSI_U               = 0x55,
  kVK_ANSI_V               = 0x56,
  kVK_ANSI_W               = 0x57,
  kVK_ANSI_X               = 0x58,
  kVK_ANSI_Y               = 0x59,
  kVK_ANSI_Z               = 0x5A,
  kVK_ANSI_0               = 0x30,
  kVK_ANSI_1               = 0x31,
  kVK_ANSI_2               = 0x32,
  kVK_ANSI_3               = 0x33,
  kVK_ANSI_4               = 0x34,
  kVK_ANSI_5               = 0x35,
  kVK_ANSI_6               = 0x36,
  kVK_ANSI_7               = 0x37,
  kVK_ANSI_8               = 0x38,
  kVK_ANSI_9               = 0x39,
  kVK_ANSI_Grave           = 0xC0,
  kVK_ANSI_Minus           = 0xBD,
  kVK_ANSI_Equal           = 0xBB,
  kVK_ANSI_LeftBracket     = 0xDB,
  kVK_ANSI_RightBracket    = 0xDD,
  kVK_ANSI_Backslash       = 0xDC,
  kVK_ANSI_Semicolon       = 0xBA,
  kVK_ANSI_Quote           = 0xDE,
  kVK_ANSI_Comma           = 0xBC,
  kVK_ANSI_Period          = 0xBE,
  kVK_ANSI_Slash           = 0xBF,
  kVK_ANSI_Keypad0         = 0x60,
  kVK_ANSI_Keypad1         = 0x61,
  kVK_ANSI_Keypad2         = 0x62,
  kVK_ANSI_Keypad3         = 0x63,
  kVK_ANSI_Keypad4         = 0x64,
  kVK_ANSI_Keypad5         = 0x65,
  kVK_ANSI_Keypad6         = 0x66,
  kVK_ANSI_Keypad7         = 0x67,
  kVK_ANSI_Keypad8         = 0x68,
  kVK_ANSI_Keypad9         = 0x69,
  kVK_ANSI_KeypadDecimal   = 0x6E,
  kVK_ANSI_KeypadMultiply  = 0x6A,
  kVK_ANSI_KeypadPlus      = 0x6B,
  kVK_ANSI_KeypadMinus     = 0x6D,
  kVK_ANSI_KeypadDivide    = 0x6F,
  kVK_ANSI_KeypadEquals    = 0x92,
  kVK_ANSI_KeypadClear     = 0x90,
  kVK_ANSI_KeypadEnter     = 0x10D,
  kVK_Return               = 0x0D,
  kVK_Tab                  = 0x09,
  kVK_Space                = 0x20,
  kVK_Delete               = 0x08,
  kVK_ForwardDelete        = 0x2E,
  kVK_Escape               = 0x1B,
  kVK_Command              = 0x5B,
  kVK_RightCommand         = 0x5C,
  kVK_Shift                = 0x10,
  kVK_RightShift           = 0xA1,
  kVK_Option               = 0x12,
  kVK_RightOption          = 0xA5,
  kVK_Control              = 0x11,
  kVK_RightControl         = 0xA3,
  kVK_CapsLock             = 0x14,
  kVK_Function             = 0x1FF,
  kVK_LeftArrow            = 0x25,
  kVK_RightArrow           = 0x27,
  kVK_DownArrow            = 0x28,
  kVK_UpArrow              = 0x26,
  kVK_Home                 = 0x24,
  kVK_End                  = 0x23,
  kVK_PageUp               = 0x21,
  kVK_PageDown             = 0x22,
  kVK_Help                 = 0x2D,
  kVK_ContextualMenu       = 0x5D,
  kVK_VolumeUp             = 0xAF,
  kVK_VolumeDown           = 0xAE,
  kVK_Mute                 = 0xAD,
  kVK_F1                   = 0x70,
  kVK_F2                   = 0x71,
  kVK_F3                   = 0x72,
  kVK_F4                   = 0x73,
  kVK_F5                   = 0x74,
  kVK_F6                   = 0x75,
  kVK_F7                   = 0x76,
  kVK_F8                   = 0x77,
  kVK_F9                   = 0x78,
  kVK_F10                  = 0x79,
  kVK_F11                  = 0x7A,
  kVK_F12                  = 0x7B,
  kVK_F13                  = 0x7C,
  kVK_F14                  = 0x7D,
  kVK_F15                  = 0x7E,
  kVK_F16                  = 0x7F,
  kVK_F17                  = 0x80,
  kVK_F18                  = 0x81,
  kVK_F19                  = 0x82,
  kVK_F20                  = 0x83,
  kVK_ISO_Section          = 0xE2,
  kVK_JIS_Yen              = 0x1DC,
  kVK_JIS_Underscore       = 0x1E2,
  kVK_JIS_KeypadComma      = 0x6C,
  kVK_JIS_Eisu             = 0x1A,
  kVK_JIS_Kana             = 0x16
};

#else

#if !defined(__linux__)
#warning "The kVK_ key codes aren't known for this platform. Using those of Linux, which may not match -[NSEvent keyCode]."
#endif

/* X11's key codes on Linux, which Wayland and GTK use as well: the kernel's
 * (KEY_... in <linux/input-event-codes.h>) plus 8.
 */
enum {
  kVK_ANSI_A               = 38,
  kVK_ANSI_B               = 56,
  kVK_ANSI_C               = 54,
  kVK_ANSI_D               = 40,
  kVK_ANSI_E               = 26,
  kVK_ANSI_F               = 41,
  kVK_ANSI_G               = 42,
  kVK_ANSI_H               = 43,
  kVK_ANSI_I               = 31,
  kVK_ANSI_J               = 44,
  kVK_ANSI_K               = 45,
  kVK_ANSI_L               = 46,
  kVK_ANSI_M               = 58,
  kVK_ANSI_N               = 57,
  kVK_ANSI_O               = 32,
  kVK_ANSI_P               = 33,
  kVK_ANSI_Q               = 24,
  kVK_ANSI_R               = 27,
  kVK_ANSI_S               = 39,
  kVK_ANSI_T               = 28,
  kVK_ANSI_U               = 30,
  kVK_ANSI_V               = 55,
  kVK_ANSI_W               = 25,
  kVK_ANSI_X               = 53,
  kVK_ANSI_Y               = 29,
  kVK_ANSI_Z               = 52,
  kVK_ANSI_0               = 19,
  kVK_ANSI_1               = 10,
  kVK_ANSI_2               = 11,
  kVK_ANSI_3               = 12,
  kVK_ANSI_4               = 13,
  kVK_ANSI_5               = 14,
  kVK_ANSI_6               = 15,
  kVK_ANSI_7               = 16,
  kVK_ANSI_8               = 17,
  kVK_ANSI_9               = 18,
  kVK_ANSI_Grave           = 49,
  kVK_ANSI_Minus           = 20,
  kVK_ANSI_Equal           = 21,
  kVK_ANSI_LeftBracket     = 34,
  kVK_ANSI_RightBracket    = 35,
  kVK_ANSI_Backslash       = 51,
  kVK_ANSI_Semicolon       = 47,
  kVK_ANSI_Quote           = 48,
  kVK_ANSI_Comma           = 59,
  kVK_ANSI_Period          = 60,
  kVK_ANSI_Slash           = 61,
  kVK_ANSI_Keypad0         = 90,
  kVK_ANSI_Keypad1         = 87,
  kVK_ANSI_Keypad2         = 88,
  kVK_ANSI_Keypad3         = 89,
  kVK_ANSI_Keypad4         = 83,
  kVK_ANSI_Keypad5         = 84,
  kVK_ANSI_Keypad6         = 85,
  kVK_ANSI_Keypad7         = 79,
  kVK_ANSI_Keypad8         = 80,
  kVK_ANSI_Keypad9         = 81,
  kVK_ANSI_KeypadDecimal   = 91,
  kVK_ANSI_KeypadMultiply  = 63,
  kVK_ANSI_KeypadPlus      = 86,
  kVK_ANSI_KeypadMinus     = 82,
  kVK_ANSI_KeypadDivide    = 106,
  kVK_ANSI_KeypadEquals    = 125,
  kVK_ANSI_KeypadClear     = 77,
  kVK_ANSI_KeypadEnter     = 104,
  kVK_Return               = 36,
  kVK_Tab                  = 23,
  kVK_Space                = 65,
  kVK_Delete               = 22,
  kVK_ForwardDelete        = 119,
  kVK_Escape               = 9,
  kVK_Command              = 133,
  kVK_RightCommand         = 134,
  kVK_Shift                = 50,
  kVK_RightShift           = 62,
  kVK_Option               = 64,
  kVK_RightOption          = 108,
  kVK_Control              = 37,
  kVK_RightControl         = 105,
  kVK_CapsLock             = 66,
  kVK_Function             = 472,
  kVK_LeftArrow            = 113,
  kVK_RightArrow           = 114,
  kVK_DownArrow            = 116,
  kVK_UpArrow              = 111,
  kVK_Home                 = 110,
  kVK_End                  = 115,
  kVK_PageUp               = 112,
  kVK_PageDown             = 117,
  kVK_Help                 = 118,
  kVK_ContextualMenu       = 135,
  kVK_VolumeUp             = 123,
  kVK_VolumeDown           = 122,
  kVK_Mute                 = 121,
  kVK_F1                   = 67,
  kVK_F2                   = 68,
  kVK_F3                   = 69,
  kVK_F4                   = 70,
  kVK_F5                   = 71,
  kVK_F6                   = 72,
  kVK_F7                   = 73,
  kVK_F8                   = 74,
  kVK_F9                   = 75,
  kVK_F10                  = 76,
  kVK_F11                  = 95,
  kVK_F12                  = 96,
  kVK_F13                  = 191,
  kVK_F14                  = 192,
  kVK_F15                  = 193,
  kVK_F16                  = 194,
  kVK_F17                  = 195,
  kVK_F18                  = 196,
  kVK_F19                  = 197,
  kVK_F20                  = 198,
  kVK_ISO_Section          = 94,
  kVK_JIS_Yen              = 132,
  kVK_JIS_Underscore       = 97,
  kVK_JIS_KeypadComma      = 129,
  kVK_JIS_Eisu             = 131,
  kVK_JIS_Kana             = 130
};

#endif

/* Icon type codes, for NSFileTypeForHFSTypeCode().  NSWorkspace knows the
 * generic ones; others give the unknown file's icon.  There are no IconRefs.
 */
enum {
  kGenericApplicationIcon  = 0x4150504c, /* 'APPL' */
  kGenericDocumentIcon     = 0x646f6375, /* 'docu' */
  kGenericFolderIcon       = 0x666c6472, /* 'fldr' */
  kUnknownFSObjectIcon     = 0x756e6673, /* 'unfs' */
  kAliasBadgeIcon          = 0x61626467, /* 'abdg' */
  kSystemIconsCreator      = 0x6d616373  /* 'macs' */
};

#endif /* _GNUstep_H_CARBON */
#endif /* __APPLE__ */

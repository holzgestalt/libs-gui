/*
   CATransaction.h

   Core Animation's transactions.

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

#if defined(__APPLE__)
#include_next <QuartzCore/CATransaction.h>
#else
#ifndef _GNUstep_H_CATransaction
#define _GNUstep_H_CATransaction

#import <AppKit/AppKitDefines.h>
#import <Foundation/NSObject.h>
#import <QuartzCore/CAMediaTiming.h>

@class NSString;
@class CAMediaTimingFunction;

APPKIT_EXPORT NSString * const kCATransactionAnimationDuration;
APPKIT_EXPORT NSString * const kCATransactionDisableActions;
APPKIT_EXPORT NSString * const kCATransactionAnimationTimingFunction;
APPKIT_EXPORT NSString * const kCATransactionCompletionBlock;

/**
 * <p>A group of changes to layers, with the values the animations of those
 * changes use.  Transactions nest, for each thread.</p>
 * <p>GNUstep's layers show a change when they are next drawn; there are no
 * implicit animations.  A transaction's completion block runs on the
 * thread's run loop after the transaction is committed, once the
 * animations added to layers while it was open have ended or been
 * removed.  Setting a value outside a transaction begins one, which is
 * committed when the run loop next runs.</p>
 */
APPKIT_EXPORT_CLASS
@interface CATransaction : NSObject

+ (void) begin;
+ (void) commit;
+ (void) flush;
+ (void) lock;
+ (void) unlock;

+ (CFTimeInterval) animationDuration;
+ (void) setAnimationDuration: (CFTimeInterval)duration;
+ (CAMediaTimingFunction *) animationTimingFunction;
+ (void) setAnimationTimingFunction: (CAMediaTimingFunction *)function;
+ (BOOL) disableActions;
+ (void) setDisableActions: (BOOL)flag;
#if __has_feature(blocks)
+ (void (^)(void)) completionBlock;
+ (void) setCompletionBlock: (void (^)(void))block;
#endif

/** The value for key in the innermost transaction that has one. */
+ (id) valueForKey: (NSString *)key;
+ (void) setValue: (id)anObject forKey: (NSString *)key;

@end

#endif /* _GNUstep_H_CATransaction */
#endif /* __APPLE__ */

/**  <title>NSKeyValueBinding informal protocol reference</title>

   Implementation of KeyValueBinding for GNUStep

   Copyright (C) 2007 Free Software Foundation, Inc.

   Written by:  Chris Farber <chris@chrisfarber.net>
   Date: 2007
   Author: Fred Kiefer <fredkiefer@gmx.de>
   Date: Decembre 2007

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

#import <Foundation/NSNull.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDebug.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSEnumerator.h>
#import <Foundation/NSException.h>
#import <Foundation/NSInvocation.h>
#import <Foundation/NSKeyValueObserving.h>
#import <Foundation/NSKeyValueCoding.h>
#import <Foundation/NSLock.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSValueTransformer.h>
#import <Foundation/NSLock.h>

#import "AppKit/NSArrayController.h"
#import "AppKit/NSKeyValueBinding.h"
#import "AppKit/NSOutlineView.h"
#import "AppKit/NSTableColumn.h"
#import "AppKit/NSTableView.h"
#import "GSBindingHelpers.h"
#import "GSFastEnumeration.h"

#import <objc/runtime.h>

/* Whether setValue:forKey: finds a setter or an instance variable for the
   key, without raising for an undefined key. */
static BOOL
GSObjectCanSetKey (id object, NSString *key)
{
  NSUInteger length = [key length];
  NSString *name;
  Class class;

  if (length == 0 || [key rangeOfString: @"."].location != NSNotFound)
    {
      return NO;
    }
  name = [[[key substringToIndex: 1] uppercaseString]
    stringByAppendingString: [key substringFromIndex: 1]];
  if ([object respondsToSelector: NSSelectorFromString
    ([NSString stringWithFormat: @"set%@:", name])]
    || [object respondsToSelector: NSSelectorFromString
    ([NSString stringWithFormat: @"_set%@:", name])])
    {
      return YES;
    }
  if (![[object class] accessInstanceVariablesDirectly])
    {
      return NO;
    }
  for (class = [object class]; class != Nil; class = class_getSuperclass (class))
    {
      NSString *ivars[4];
      int i;

      ivars[0] = [@"_" stringByAppendingString: key];
      ivars[1] = [@"_is" stringByAppendingString: name];
      ivars[2] = key;
      ivars[3] = [@"is" stringByAppendingString: name];
      for (i = 0; i < 4; i++)
        {
          if (class_getInstanceVariable (class, [ivars[i] UTF8String]) != NULL)
            {
              return YES;
            }
        }
    }
  return NO;
}

@implementation NSObject (NSKeyValueBindingCreation)

+ (void) exposeBinding: (NSString *)binding
{
  [GSKeyValueBinding exposeBinding: binding forClass: [self class]];
}

- (NSArray *) exposedBindings
{
  NSMutableArray *exposedBindings = [NSMutableArray array];
  NSArray *tmp;
  Class class = [self class];

  while (class && class != [NSObject class])
    {
      tmp = [GSKeyValueBinding exposedBindingsForClass: class];
      if (tmp != nil)
        {
          NSUInteger i;

          /* A class may expose a binding its superclass also exposes.  */
          for (i = 0; i < [tmp count]; i++)
            {
              id name = [tmp objectAtIndex: i];

              if ([exposedBindings containsObject: name] == NO)
                {
                  [exposedBindings addObject: name];
                }
            }
        }
  
      class = [class superclass];
    }

  return exposedBindings;
}

- (Class) valueClassForBinding: (NSString *)binding
{
  return [NSString class];
}

- (void) bind: (NSString *)binding 
     toObject: (id)anObject
  withKeyPath: (NSString *)keyPath
      options: (NSDictionary *)options
{
  if ((anObject == nil)
      || (keyPath == nil))
    {
      NSLog(@"No object or path for binding on %@ for %@", self, binding);
      return;
    }

  /* As in AppKit, a binding need not be exposed: any key of the receiver
     that key-value coding can set binds to it, as the content of an
     array controller or a property of the application's own classes. */
  if ([[self exposedBindings] containsObject: binding]
    || GSObjectCanSetKey (self, binding))
    {
      GSKeyValueBinding *kvb;

      [self unbind: binding];
      kvb = [[GSKeyValueBinding alloc] initWithBinding: binding 
                                              withName: binding 
                                              toObject: anObject
                                           withKeyPath: keyPath
                                               options: options
                                            fromObject: self];
      // The binding will be retained in the binding table
      RELEASE(kvb);
    }
  else
    {
      NSLog(@"No binding exposed on %@ for %@", self, binding);
    }
}

- (NSDictionary *) infoForBinding: (NSString *)binding
{
  return [GSKeyValueBinding infoForBinding: binding forObject: self];
}

- (void) unbind: (NSString *)binding
{
  [GSKeyValueBinding unbind: binding forObject: self];
}

@end

static NSRecursiveLock *bindingLock = nil;
static NSMapTable *classTable = NULL;      //available bindings
static NSMapTable *objectTable = NULL;     //bound bindings

typedef enum {
  GSBindingOperationAnd = 0,
  GSBindingOperationOr
} GSBindingOperationKind;

//TODO: document
BOOL GSBindingResolveMultipleValueBool(NSString *key, NSDictionary *bindings,
    GSBindingOperationKind operationKind);

//TODO: document
void GSBindingInvokeAction(NSString *targetKey, NSString *argumentKey,
    NSDictionary *bindings);

@implementation GSKeyValueBinding

+ (void) initialize
{
  if (self == [GSKeyValueBinding class])
    {
      bindingLock = [NSRecursiveLock new];
      classTable = NSCreateMapTable(NSNonOwnedPointerMapKeyCallBacks,
          NSObjectMapValueCallBacks, 128);
      objectTable = NSCreateMapTable(NSNonRetainedObjectMapKeyCallBacks,
          NSObjectMapValueCallBacks, 128);
    }
}

+ (void) exposeBinding: (NSString *)binding forClass: (Class)clazz
{
  NSMutableArray *bindings;

  [bindingLock lock];
  bindings = (NSMutableArray *)NSMapGet(classTable, (void*)clazz);
  if (bindings == nil)
    {
      bindings = [[NSMutableArray alloc] initWithCapacity: 5];
      NSMapInsert(classTable, (void*)clazz, (void*)bindings);
      RELEASE(bindings);
    }
  [bindings addObject: binding];
  [bindingLock unlock];
}

+ (NSArray *) exposedBindingsForClass: (Class)clazz
{
  NSArray *tmp;

  if (!classTable)
    return nil;

  [bindingLock lock];
  tmp = NSMapGet(classTable, (void*)clazz);
  [bindingLock unlock];
  
  return tmp;
}

+ (GSKeyValueBinding *) getBinding: (NSString *)binding 
                         forObject: (id)anObject
{
  NSMutableDictionary *bindings;
  GSKeyValueBinding *theBinding = nil;

  if (!objectTable)
    return nil;

  NSDebugLLog(@"NSBinding", @"+++ called with %@, %@", binding, anObject);
  [bindingLock lock];
  bindings = (NSMutableDictionary *)NSMapGet(objectTable, (void *)anObject);

  NSDebugLLog(@"NSBinding", @"+++ Bindings found for %@ => %@", anObject, bindings);
  if (bindings != nil)
    {
      theBinding = (GSKeyValueBinding*)[bindings objectForKey: binding];
    }
  [bindingLock unlock];

  return theBinding;
}

+ (NSDictionary *) infoForBinding: (NSString *)binding 
                        forObject: (id)anObject
{
  GSKeyValueBinding *theBinding;

  theBinding = [self getBinding: binding forObject: anObject];
  if (theBinding == nil)
    return nil;

  return theBinding->info;
}

+ (void) unbind: (NSString *)binding 
      forObject: (id)anObject
{
  NSMutableDictionary *bindings;
  GSKeyValueBinding *theBinding;

  if (!objectTable)
    return;

  [bindingLock lock];
  bindings = (NSMutableDictionary *)NSMapGet(objectTable, (void *)anObject);
  if (bindings != nil)
    {
      theBinding = (GSKeyValueBinding*)[bindings objectForKey: binding];
      if (theBinding != nil)
        {
          if (theBinding->observing)
            {
              [[theBinding observedObject] removeObserver: theBinding
                forKeyPath: [theBinding->info objectForKey: NSObservedKeyPathKey]];
              theBinding->observing = NO;
            }
          [bindings setValue: nil forKey: binding];
        }
    }
  [bindingLock unlock];
}

+ (void) unbindAllForObject: (id)anObject
{
  NSEnumerator *enumerator;
  NSString *binding;
  NSDictionary *list;

  if (!objectTable)
    return;

  [bindingLock lock];
  list = (NSDictionary *)NSMapGet(objectTable, (void *)anObject);
  if (list != nil)
    {
      NSArray *keys = [list allKeys];

      enumerator = [keys objectEnumerator];
      while ((binding = [enumerator nextObject]))
        {
          [anObject unbind: binding];
        }
      NSMapRemove(objectTable, (void *)anObject);
    }
  [bindingLock unlock];
}

- (id) initWithBinding: (NSString *)binding 
              withName: (NSString *)name
              toObject: (id)dest
           withKeyPath: (NSString *)keyPath
               options: (NSDictionary *)options
            fromObject: (id)source
{
  NSMutableDictionary *bindings;
  
  src = source;
  if (options == nil)
    {
      info = [[NSDictionary alloc] initWithObjectsAndKeys:
        dest, NSObservedObjectKey,
        keyPath, NSObservedKeyPathKey,
        nil];
    }
  else
    {
      info = [[NSDictionary alloc] initWithObjectsAndKeys:
        dest, NSObservedObjectKey,
        keyPath, NSObservedKeyPathKey,
        options, NSOptionsKey,
        nil];
    }
    
  [self updateObservationForBinding: binding];

  [bindingLock lock];
  bindings = (NSMutableDictionary *)NSMapGet(objectTable, (void *)source);
  if (bindings == nil)
    {
      bindings = [NSMutableDictionary new];
      NSMapInsert(objectTable, (void*)source, (void*)bindings);
      RELEASE(bindings);
    }
  [bindings setObject: self forKey: name];
  [bindingLock unlock];

  if (observing)
    {
      [self setValueFor: binding];
    }

  return self;
}

- (void)dealloc
{
  DESTROY(info);
  src = nil; 
  [super dealloc];
}

- (id) observedObject
{
  return [info objectForKey: NSObservedObjectKey];
}

/* An array controller's arrangedObjects.<key> observes every object in the
   array. A table outside a window has no rows to display, even if its
   visibleRect is unbounded. Keep the binding itself for queries and edits.
   The selection stays observed, as it is one key: a hidden table and its
   controller keep the same selection both ways, as in AppKit. */
- (BOOL) _shouldObserveBinding: (NSString *)binding
{
  NSTableView *table;
  NSString *path = [info objectForKey: NSObservedKeyPathKey];

  if (![[self observedObject] isKindOfClass: [NSArrayController class]])
    {
      return YES;
    }
  if ([src isKindOfClass: [NSTableColumn class]]
      && [binding isEqual: NSValueBinding]
      && [path hasPrefix: @"arrangedObjects."])
    {
      table = [src tableView];
    }
  else if ([src isKindOfClass: [NSTableView class]]
           && [binding isEqual: NSContentBinding]
           && [path isEqual: @"arrangedObjects"])
    {
      table = src;
    }
  else
    {
      return YES;
    }
  return [table isKindOfClass: [NSOutlineView class]]
    || ([table window] != nil && ![table isHiddenOrHasHiddenAncestor]);
}

/* Return YES only on activation. The table can then refresh all the
   newly active bindings together, after registering its columns. */
- (BOOL) updateObservationForBinding: (NSString *)binding
{
  BOOL active = [self _shouldObserveBinding: binding];
  id dest = [self observedObject];
  NSString *path = [info objectForKey: NSObservedKeyPathKey];

  if (active == observing)
    {
      return NO;
    }
  if (active)
    {
      [dest addObserver: self forKeyPath: path
                 options: NSKeyValueObservingOptionNew context: binding];
    }
  else
    {
      [dest removeObserver: self forKeyPath: path];
    }
  observing = active;
  return active;
}

- (BOOL) isObserving
{
  return observing;
}

- (id) destinationValue
{
  id newValue;
  id dest;
  NSString *keyPath;
  NSDictionary *options;

  dest = [info objectForKey: NSObservedObjectKey];
  keyPath = [info objectForKey: NSObservedKeyPathKey];
  options = [info objectForKey: NSOptionsKey];
  newValue = [dest valueForKeyPath: keyPath];
  return [self transformValue: newValue withOptions: options];
}

/* A column binding maps the property over the whole array. For a single
   cell, read the same property on just the requested object. Transform a
   one-element array so an array-valued property is still one cell value. */
- (id) destinationValueForRow: (NSInteger)row
{
  id controller = [self observedObject];
  NSString *path = [info objectForKey: NSObservedKeyPathKey];
  NSString *prefix = @"arrangedObjects.";
  id value;
  NSDictionary *options;

  if (![controller isKindOfClass: [NSArrayController class]]
      || ![path hasPrefix: prefix]
      || [path rangeOfString: @"@"].location != NSNotFound)
    {
      return [[self destinationValue] objectAtIndex: row];
    }

  value = [[[controller arrangedObjects] objectAtIndex: row]
    valueForKeyPath: [path substringFromIndex: [prefix length]]];
  if (value == nil)
    {
      value = [NSNull null];
    }
  options = [info objectForKey: NSOptionsKey];
  if ([options objectForKey: NSValueTransformerBindingOption] != nil
      || [options objectForKey: NSValueTransformerNameBindingOption] != nil)
    {
      NSArray *values = [self transformValue: [NSArray arrayWithObject: value]
                                 withOptions: options];
      return [values objectAtIndex: 0];
    }
  return value;
}

- (id) sourceValueFor: (NSString *)binding
{
  id newValue;
  NSDictionary *options;

  options = [info objectForKey: NSOptionsKey];
  newValue = [src valueForKeyPath: binding];
  return [self reverseTransformValue: newValue withOptions: options];
}

- (void) setValueFor: (NSString *)binding 
{
  id value = [self destinationValue];

  NSDebugLLog(@"NSBinding", @"setValueFor: binding %@, source %@ value %@", binding, src, value);
  [src setValue: value forKey: binding];
}

- (void) reverseSetValue: (id)value
{
  NSString *keyPath;
  id dest;

  keyPath = [info objectForKey: NSObservedKeyPathKey];
  dest = [info objectForKey: NSObservedObjectKey];
  NSDebugLLog(@"NSBinding", @"reverseSetValue: keyPath %@, dest %@ value %@", keyPath, dest, value);
  inReverseSet = YES;
  [dest setValue: value forKeyPath: keyPath];
  inReverseSet = NO;
}

- (void) reverseSetValueFor: (NSString *)binding
{
  [self reverseSetValue: [self sourceValueFor: binding]];
}

- (void) observeValueForKeyPath: (NSString *)keyPath
                       ofObject: (id)object
                         change: (NSDictionary *)change
                        context: (void *)context
{
  NSString *binding = (NSString *)context;
  NSDictionary *options;
  id newValue;

  if (inReverseSet)
    {
      return;
    }

  if (change != nil)
    {
      options = [info objectForKey: NSOptionsKey];
      newValue = [change objectForKey: NSKeyValueChangeNewKey];
      newValue = [self transformValue: newValue withOptions: options];
      NSDebugLLog(@"NSBinding", @"observeValueForKeyPath: binding %@, keyPath %@, source %@ value %@", binding, keyPath, src, newValue);
      [src setValue: newValue forKey: binding];
    }
}

- (id) transformValue: (id)value withOptions: (NSDictionary *)options
{
  NSString *valueTransformerName;
  NSValueTransformer *valueTransformer;
  NSString *placeholder;

  if (value == NSMultipleValuesMarker)
    {
      placeholder = [options objectForKey: NSMultipleValuesPlaceholderBindingOption];
      if (placeholder == nil)
        {
          placeholder = @"Multiple Values";
        }
      return placeholder;
    }
  if (value == NSNoSelectionMarker)
    {
      placeholder = [options objectForKey: NSNoSelectionPlaceholderBindingOption];
      if (placeholder == nil)
        {
          placeholder = @"No Selection";
        }
      return placeholder;
    }
  if (value == NSNotApplicableMarker)
    {
      if ([[options objectForKey: NSRaisesForNotApplicableKeysBindingOption]
          boolValue])
        {
          [NSException raise: NSGenericException
                      format: @"This binding does not accept not applicable keys"];
        }

      placeholder = [options objectForKey:
        NSNotApplicablePlaceholderBindingOption];
      if (placeholder == nil)
        {
          placeholder = @"Not Applicable";
        }
      return placeholder;
    }
  if (value == [NSNull null])
    {
      value = nil;
    }

  valueTransformerName = [options objectForKey:
    NSValueTransformerNameBindingOption];
  if (valueTransformerName != nil)
    {
      valueTransformer = [NSValueTransformer valueTransformerForName:
                                                 valueTransformerName];
    }
  else
    {
      valueTransformer = [options objectForKey:
                                      NSValueTransformerBindingOption];
    }

  if (valueTransformer != nil)
    {
      if ([value isKindOfClass: [NSArray class]])
        {
          NSArray *oldValue = (NSArray *)value;
          NSMutableArray *newValue = [[NSMutableArray alloc] initWithCapacity: [oldValue count]];
          id<NSFastEnumeration> enumerator = oldValue;

          FOR_IN (id, obj, enumerator)
            [newValue addObject: [valueTransformer transformedValue: obj]];
          END_FOR_IN(enumerator)
          value = AUTORELEASE(newValue);
        }
      else
        {
          value = [valueTransformer transformedValue: value];
        }
    }

  /* As on macOS, a nil value goes through the transformer too, so that
   * NSNegateBoolean makes YES of a missing key and NSIsNil can test it.
   * The null placeholder shows when the result is nil.  */
  if (value == nil || value == [NSNull null])
    {
      placeholder = [options objectForKey:
        NSNullPlaceholderBindingOption];
      return placeholder;
    }
  return value;
}

- (id) reverseTransformValue: (id)value withOptions: (NSDictionary *)options
{
  NSString *valueTransformerName;
  NSValueTransformer *valueTransformer;

  valueTransformerName = [options objectForKey:
    NSValueTransformerNameBindingOption];
  if (valueTransformerName != nil)
    {
      valueTransformer = [NSValueTransformer valueTransformerForName:
                                                 valueTransformerName];
    }
  else
    {
      valueTransformer = [options objectForKey:
                                      NSValueTransformerBindingOption];
    }

  if ((valueTransformer != nil) && [[valueTransformer class]
                                       allowsReverseTransformation])
    {
      value = [valueTransformer reverseTransformedValue: value];
    }

  return value;
}

- (NSString*) description
{
  return [NSString stringWithFormat: 
                     @"GSKeyValueBinding src (%@) info %@", src, info];
}

@end

@implementation GSKeyValueOrBinding : GSKeyValueBinding 

- (void) setValueFor: (NSString *)binding 
{
  NSDictionary *bindings;
  BOOL res;
  
  if (!objectTable)
    return;

 [bindingLock lock];
  bindings = (NSDictionary *)NSMapGet(objectTable, (void *)src);
  if (!bindings)
    return;

  res = GSBindingResolveMultipleValueBool(binding, bindings,
                                          GSBindingOperationOr);
  [bindingLock unlock];
  [src setValue: [NSNumber numberWithBool: res] forKey: binding];
}

- (void) observeValueForKeyPath: (NSString *)keyPath
                       ofObject: (id)object
                         change: (NSDictionary *)change
                        context: (void *)context
{
  [self setValueFor: (NSString*)context];
}

@end

@implementation GSKeyValueAndBinding : GSKeyValueBinding 

- (void) setValueFor: (NSString *)binding 
{
  NSDictionary *bindings;
  BOOL res;
  
  if (!objectTable)
    return;

  [bindingLock lock];
  bindings = (NSDictionary *)NSMapGet(objectTable, (void *)src);
  if (!bindings)
    return;

  res = GSBindingResolveMultipleValueBool(binding, bindings,
                                          GSBindingOperationAnd);
  [bindingLock unlock];
  [src setValue: [NSNumber numberWithBool: res] forKey: binding];
}

- (void) observeValueForKeyPath: (NSString *)keyPath
                       ofObject: (id)object
                         change: (NSDictionary *)change
                        context: (void *)context
{
  [self setValueFor: (NSString*)context];
}

@end

BOOL NSIsControllerMarker(id object)
{
  return [NSMultipleValuesMarker isEqual: object]
    || [NSNoSelectionMarker isEqual: object]
    || [NSNotApplicableMarker isEqual: object];
}

//Helper functions
BOOL GSBindingResolveMultipleValueBool(NSString *key, NSDictionary *bindings,
    GSBindingOperationKind operationKind)
{
  NSString *bindingName;
  NSDictionary *info;
  int count = 1;
  id object;
  NSString *keyPath;
  id value;
  NSDictionary *options;
  GSKeyValueBinding *theBinding;

  bindingName = key;
  while ((theBinding = [bindings objectForKey: bindingName]))
    {
      info = theBinding->info;
      object = [info objectForKey: NSObservedObjectKey];
      keyPath = [info objectForKey: NSObservedKeyPathKey];
      options = [info objectForKey: NSOptionsKey];

      value = [object valueForKeyPath: keyPath];
      value = [theBinding transformValue: value withOptions: options];
      if ([value boolValue] == operationKind)
        {
          return operationKind;
        }
      bindingName = [NSString stringWithFormat: @"%@%i", key, ++count];
    }
  return !operationKind;
}

void GSBindingInvokeAction(NSString *targetKey, NSString *argumentKey,
    NSDictionary *bindings)
{
  NSString *bindingName;
  NSDictionary *info;
  NSDictionary *options;
  int count = 1;
  id object;
  id target;
  SEL selector;
  NSString *keyPath;
  NSInvocation *invocation;
  GSKeyValueBinding *theBinding;

  theBinding = [bindings objectForKey: targetKey];
  info = theBinding->info;
  object = [info objectForKey: NSObservedObjectKey];
  keyPath = [info objectForKey: NSObservedKeyPathKey];
  options = [info objectForKey: NSOptionsKey];

  target = [object valueForKeyPath: keyPath];
  selector = NSSelectorFromString([options objectForKey: 
      NSSelectorNameBindingOption]);
  if (target == nil || selector == NULL) return;

  invocation = [NSInvocation invocationWithMethodSignature:
    [target methodSignatureForSelector: selector]];
  [invocation setSelector: selector];

  bindingName = argumentKey;
  while ((theBinding = [bindings objectForKey: bindingName]))
    {
      info = theBinding->info;
      object = [info objectForKey: NSObservedObjectKey];
      keyPath = [info objectForKey: NSObservedKeyPathKey];
      if ((object = [object valueForKeyPath: keyPath]))
        {
          [invocation setArgument: object atIndex: ++count];
        }
      bindingName = [NSString stringWithFormat: @"%@%i", argumentKey, count];
    }
  [invocation invoke];
}


/* The markers are the constant strings in externs.m, so that existing
 * comparisons with NSMultipleValuesMarker and the others still hold.
 */
@implementation NSBindingSelectionMarker

static NSMutableDictionary *defaultPlaceholders = nil;
static NSLock *defaultPlaceholdersLock = nil;

+ (void) initialize
{
  if (self == [NSBindingSelectionMarker class])
    {
      defaultPlaceholders = [[NSMutableDictionary alloc] init];
      defaultPlaceholdersLock = [[NSLock alloc] init];
    }
}

+ (NSBindingSelectionMarker *) multipleValuesSelectionMarker
{
  return NSMultipleValuesMarker;
}

+ (NSBindingSelectionMarker *) noSelectionMarker
{
  return NSNoSelectionMarker;
}

+ (NSBindingSelectionMarker *) notApplicableSelectionMarker
{
  return NSNotApplicableMarker;
}

- (id) copyWithZone: (NSZone *)zone
{
  return RETAIN(self);
}

static NSString *
placeholderKey(id marker, Class objectClass, NSString *binding)
{
  return [NSString stringWithFormat: @"%@ %@ %@",
    NSStringFromClass(objectClass), binding,
    marker == nil ? (id)@"<NIL>" : marker];
}

+ (void) setDefaultPlaceholder: (id)placeholder
                     forMarker: (NSBindingSelectionMarker *)marker
                       onClass: (Class)objectClass
                   withBinding: (NSString *)binding
{
  NSString *key = placeholderKey(marker, objectClass, binding);

  [defaultPlaceholdersLock lock];
  if (placeholder == nil)
    {
      [defaultPlaceholders removeObjectForKey: key];
    }
  else
    {
      [defaultPlaceholders setObject: placeholder forKey: key];
    }
  [defaultPlaceholdersLock unlock];
}

+ (id) defaultPlaceholderForMarker: (NSBindingSelectionMarker *)marker
                           onClass: (Class)objectClass
                       withBinding: (NSString *)binding
{
  id placeholder = nil;

  [defaultPlaceholdersLock lock];
  while (objectClass != Nil && placeholder == nil)
    {
      placeholder = [defaultPlaceholders objectForKey:
        placeholderKey(marker, objectClass, binding)];
      objectClass = [objectClass superclass];
    }
  RETAIN(placeholder);
  [defaultPlaceholdersLock unlock];
  return AUTORELEASE(placeholder);
}

@end

@implementation NSObject (NSPlaceholder)

+ (id) defaultPlaceholderForMarker: (id)marker
                       withBinding: (NSString *)binding
{
  return [NSBindingSelectionMarker defaultPlaceholderForMarker: marker
                                                       onClass: self
                                                   withBinding: binding];
}

+ (void) setDefaultPlaceholder: (id)placeholder
                     forMarker: (id)marker
                   withBinding: (NSString *)binding
{
  [NSBindingSelectionMarker setDefaultPlaceholder: placeholder
                                        forMarker: marker
                                          onClass: self
                                      withBinding: binding];
}

@end

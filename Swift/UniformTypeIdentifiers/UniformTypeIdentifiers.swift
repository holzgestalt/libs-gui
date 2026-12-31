// The Swift overlay of GNUstep's UniformTypeIdentifiers: UTType as Apple's
// Swift shows it, with its constants (UTCoreTypes.swift). Apple's UTType is
// a struct; this one is GNUstep's immutable Objective-C class.

@_exported import UniformTypeIdentifiers // GNUstep's Objective-C UTType

extension UTType: @unchecked Sendable {}

extension UTType {
  // A type GNUstep knows, as Objective-C's UTType constants give it.
  static func __known(_ identifier: String) -> UTType {
    UTType(identifier) ?? UTType(importedAs: identifier)
  }
}

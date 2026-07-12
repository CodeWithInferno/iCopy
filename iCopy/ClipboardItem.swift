//
//  ClipboardItem.swift
//  iCopy
//
//  Created by Pratham Patel on 2/4/26.
//

import Foundation
import AppKit

struct ClipboardItem: Identifiable, Equatable, Codable {
    let id: UUID
    let content: String
    let date: Date
    let type: ItemType
    let imageFileName: String? // For storing image file path
    
    enum ItemType: String, Codable {
        case text
        case image
        case url
    }
    
    init(id: UUID = UUID(), content: String, date: Date, type: ItemType, imageFileName: String? = nil) {
        self.id = id
        self.content = content
        self.date = date
        self.type = type
        self.imageFileName = imageFileName
    }
    
    var formattedDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
    
    // Get the actual image from storage
    var image: NSImage? {
        guard type == .image, let fileName = imageFileName else { return nil }
        
        let fileManager = FileManager.default
        guard let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        
        let imagesDirectory = appSupport.appendingPathComponent("iCopy/Images")
        let imageURL = imagesDirectory.appendingPathComponent(fileName)
        
        guard let imageData = try? Data(contentsOf: imageURL) else { return nil }
        return NSImage(data: imageData)
    }
    
    static func == (lhs: ClipboardItem, rhs: ClipboardItem) -> Bool {
        lhs.id == rhs.id
    }
}

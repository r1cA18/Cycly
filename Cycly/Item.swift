//
//  Item.swift
//  Cycly
//
//  Created by Yamaguchi Ryo on 2025/10/27.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}

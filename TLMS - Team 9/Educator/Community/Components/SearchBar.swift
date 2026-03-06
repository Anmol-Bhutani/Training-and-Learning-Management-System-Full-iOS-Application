

import SwiftUI

struct SearchBar: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Binding var text: String
    var placeholder: String = "Search"
    
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(themeManager.colors.textSecondary)
            
            TextField(placeholder, text: $text)
                .foregroundColor(themeManager.colors.textPrimary)
            
            if !text.isEmpty {
                Button(action: {
                    text = ""
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(themeManager.colors.textSecondary)
                }
            }
        }
        .padding(10)
        .background(themeManager.colors.inputBackground)
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
}

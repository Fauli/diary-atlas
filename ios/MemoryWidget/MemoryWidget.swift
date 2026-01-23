import WidgetKit
import SwiftUI

/// Entry for the Memory Atlas widget timeline.
struct MemoryEntry: TimelineEntry {
    let date: Date
    let title: String
    let entryDate: String
    let body: String
    let moodColor: Color
    let entryCount: Int
    let hasEntries: Bool
    let photoPath: String?
}

/// Provider for the Memory Atlas widget.
struct MemoryProvider: TimelineProvider {
    private let sharedDefaults = UserDefaults(suiteName: "group.com.memoryatlas.diaryatlas")

    func placeholder(in context: Context) -> MemoryEntry {
        MemoryEntry(
            date: Date(),
            title: "Memory Atlas",
            entryDate: "",
            body: "Your memories will appear here",
            moodColor: Color(hex: "#81B29A"),
            entryCount: 0,
            hasEntries: false,
            photoPath: nil
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (MemoryEntry) -> Void) {
        completion(getEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MemoryEntry>) -> Void) {
        let entry = getEntry()

        // Update every hour (random memory changes hourly)
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }

    private func getEntry() -> MemoryEntry {
        let hasEntries = sharedDefaults?.string(forKey: "hasEntries") == "true"
        let title = sharedDefaults?.string(forKey: "memoryTitle") ?? "No memories yet"
        let entryDate = sharedDefaults?.string(forKey: "memoryDate") ?? ""
        let body = sharedDefaults?.string(forKey: "memoryBody") ?? ""
        let moodColorHex = sharedDefaults?.string(forKey: "memoryMoodColor") ?? "#81B29A"
        let entryCount = sharedDefaults?.integer(forKey: "entryCount") ?? 0
        let photoPath = sharedDefaults?.string(forKey: "memoryPhotoPath")

        return MemoryEntry(
            date: Date(),
            title: title,
            entryDate: entryDate,
            body: body,
            moodColor: Color(hex: moodColorHex),
            entryCount: entryCount,
            hasEntries: hasEntries,
            photoPath: photoPath?.isEmpty == true ? nil : photoPath
        )
    }
}

/// The Memory Atlas widget view.
struct MemoryWidgetEntryView: View {
    var entry: MemoryProvider.Entry

    @Environment(\.widgetFamily) var family

    var body: some View {
        ZStack {
            // Background
            if let photoPath = entry.photoPath,
               let uiImage = UIImage(contentsOfFile: photoPath) {
                // Photo background with gradient overlay
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)

                // Gradient overlay for text readability
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color.black.opacity(0.6),
                        Color.black.opacity(0.2),
                        Color.black.opacity(0.7)
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
            } else {
                // Default gradient background
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(hex: "#264653"),
                        Color(hex: "#1A2A3A")
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
            }

            // Content
            VStack(alignment: .leading, spacing: 4) {
                // Header with mood indicator
                HStack(spacing: 8) {
                    Circle()
                        .fill(entry.moodColor)
                        .frame(width: 10, height: 10)

                    Text(entry.title)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .shadow(color: .black.opacity(0.5), radius: 2, x: 1, y: 1)

                    Spacer()
                }

                // Date
                if !entry.entryDate.isEmpty {
                    Text(entry.entryDate)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.85))
                        .padding(.leading, 18)
                        .shadow(color: .black.opacity(0.5), radius: 2, x: 1, y: 1)
                }

                Spacer()

                // Body preview
                if !entry.body.isEmpty {
                    Text(entry.body)
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.9))
                        .lineLimit(family == .systemSmall ? 2 : 3)
                        .lineSpacing(2)
                        .shadow(color: .black.opacity(0.5), radius: 2, x: 1, y: 1)
                }

                // Footer
                if entry.entryCount > 0 {
                    Text("\(entry.entryCount) memories")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.6))
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 4)
                        .shadow(color: .black.opacity(0.5), radius: 2, x: 1, y: 1)
                }
            }
            .padding(16)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

/// The Memory Atlas widget configuration.
@main
struct MemoryWidget: Widget {
    let kind: String = "MemoryWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MemoryProvider()) { entry in
            MemoryWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Random Memory")
        .description("Shows a random memory from your diary, changing every hour")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)

        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Preview

struct MemoryWidget_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            // With photo
            MemoryWidgetEntryView(entry: MemoryEntry(
                date: Date(),
                title: "A wonderful day",
                entryDate: "Jan 15, 2024",
                body: "Had a great time at the park with friends. The weather was perfect.",
                moodColor: Color(hex: "#E07A5F"),
                entryCount: 42,
                hasEntries: true,
                photoPath: nil
            ))
            .previewContext(WidgetPreviewContext(family: .systemMedium))

            // Without photo
            MemoryWidgetEntryView(entry: MemoryEntry(
                date: Date(),
                title: "Morning thoughts",
                entryDate: "Today",
                body: "Feeling grateful for the little things in life.",
                moodColor: Color(hex: "#81B29A"),
                entryCount: 15,
                hasEntries: true,
                photoPath: nil
            ))
            .previewContext(WidgetPreviewContext(family: .systemSmall))
        }
    }
}

# Lighthouse

A minimal time-tracking iOS app with AI-powered categorization and journaling.

## Features

- **Time Tracking** - Log what you did with hourly notification prompts
- **AI Categorization** - Automatic activity categorization using Claude API
- **Analytics** - View daily, weekly, and monthly breakdowns by category
- **Journal** - Write entries with voice, video, and photo attachments
- **Calendar Sync** - Sync entries to Apple Calendar and Google Calendar
- **LLM Chat** - Ask questions about your time data and journal entries

## Requirements

- iOS 17.0+
- Xcode 15.0+
- Claude API key (get one at [console.anthropic.com](https://console.anthropic.com/))

## Setup

1. Clone the repository
2. Open `Lighthouse/Lighthouse.xcodeproj` in Xcode
3. Add your Claude API key in `Lighthouse/Config.swift`
4. Build and run on your device or simulator

## Configuration

Edit `Lighthouse/Config.swift` to add your API key:

```swift
enum Config {
    static let claudeAPIKey = "your-api-key-here"
}
```

## License

MIT

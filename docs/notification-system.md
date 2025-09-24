# Meanwhile Notification System

## Overview

The Meanwhile app now includes a comprehensive notification system designed to encourage user engagement and help users build consistent writing habits. The system is intelligent, respectful of user preferences, and adapts based on user behavior.

## Core Features

### 1. App Usage Tracking

- **Last App Open**: Tracks when the user last opened the app
- **Notification Engagement**: Records when users tap on notifications
- **Writing Streaks**: Monitors consecutive days of writing
- **Total Writing Days**: Counts total days with writing activity

### 2. Weekly Inactivity Notifications

- **Trigger**: User hasn't opened the app in 7+ days
- **Frequency**: Once per week maximum
- **Timing**: Scheduled for 10 AM the next day
- **Message**: Gentle reminder to return to writing

### 3. Auto-Disable System

- **Trigger**: User hasn't tapped on notifications for 14+ days
- **Action**: Automatically disables all engagement notifications
- **Re-enable**: Users can manually re-enable in settings
- **Purpose**: Prevents notification fatigue and respects user preferences

### 4. "Remember This" Notifications

- **Content**: Shows snippets of user's own writing from 7+ days ago
- **Frequency**: Every 3+ days maximum
- **Timing**: Random time between 2-4 PM
- **Style**: Similar to Google Photos "On This Day" feature
- **Engagement**: Links to specific entry when tapped

### 5. Milestone Celebrations

- **Streak Milestones**: 7, 30, 100 consecutive days
- **Total Milestones**: 50, 100, 365 total writing days
- **Timing**: 9 AM the next day
- **Content**: Celebratory messages with achievement recognition

### 6. Writing Prompts

- **Content**: Creative writing challenges and ideas
- **Frequency**: Every 5+ days maximum
- **Timing**: Random time between 3-6 PM
- **Variety**: 8 different types of prompts
- **Purpose**: Encourages exploration of different writing modes

### 7. New User Encouragement

- **Target**: Users with ≤7 total writing days
- **Timing**: 11 AM the next day
- **Content**: Welcome messages and writing encouragement

## Technical Implementation

### NotificationManager.swift

The enhanced `NotificationManager` class handles all notification logic:

```swift
// Key methods:
- recordAppOpen() // Called on app launch
- recordNotificationTap() // Called when notification is tapped
- scheduleEngagementNotifications() // Schedules all engagement notifications
- shouldDisableNotifications() // Checks if notifications should be disabled
- getEngagementStats() // Returns user engagement statistics
```

### UserDefaults Storage

All engagement data is stored locally using UserDefaults:

```swift
// Key storage keys:
- "lastAppOpenDate"
- "lastNotificationTapDate"
- "notificationEngagementDisabled"
- "consecutiveDaysWriting"
- "totalWritingDays"
- "lastWriteDate"
```

### App Integration

- **AppDelegate**: Handles notification responses and records taps
- **meanwhileApp.swift**: Records app opens and manages lifecycle
- **SettingsView**: Provides access to notification settings

## User Interface

### NotificationSettingsView

A dedicated settings view that allows users to:

- Configure daily reminders
- View engagement statistics
- Re-enable disabled notifications
- Understand notification types
- See privacy information

### EngagementDashboardView

A visual dashboard showing:

- Current writing streak
- Total writing days
- Last app activity
- Notification status

### StreakCelebrationView

A celebratory overlay that appears for milestone achievements:

- Animated confetti effect
- Achievement-specific messaging
- Share functionality
- Encouragement to continue writing

## Privacy & User Control

### Privacy-First Design

- All data stored locally on device
- No data shared with third parties
- User controls all notification preferences
- Transparent about data usage

### User Control

- Users can disable notifications at any time
- Clear explanation of each notification type
- Easy re-enabling of disabled notifications
- Respect for user engagement patterns

## Testing & Development

### NotificationTestView

A development tool for testing:

- Individual notification types
- Engagement statistics
- Data reset functionality
- Notification scheduling

### Debug Features

- Detailed logging of notification events
- Engagement statistics display
- Manual notification triggering
- Data reset capabilities

## Best Practices

### Notification Timing

- Avoid early morning (before 9 AM)
- Avoid late evening (after 8 PM)
- Use random timing to feel natural
- Respect user time zones

### Content Guidelines

- Keep messages positive and encouraging
- Use personal, relatable language
- Include clear calls to action
- Respect user's writing journey

### Frequency Management

- Limit to 1-2 notifications per day maximum
- Space out different notification types
- Adapt frequency based on user engagement
- Auto-disable when users don't respond

## Future Enhancements

### Potential Additions

- **Writing Time Analysis**: Suggest optimal writing times based on user patterns
- **Social Features**: Share achievements with friends (with permission)
- **Custom Notifications**: Allow users to create their own reminder types
- **Seasonal Content**: Special notifications for holidays or seasons
- **Writing Challenges**: Multi-day challenges with progress tracking

### Analytics Integration

- **Engagement Metrics**: Track which notifications are most effective
- **User Behavior**: Understand writing patterns and preferences
- **A/B Testing**: Test different notification content and timing
- **Success Metrics**: Measure impact on writing consistency

## Conclusion

The Meanwhile notification system is designed to be helpful, respectful, and effective. It uses intelligent timing, personalized content, and adaptive behavior to encourage writing habits while respecting user preferences and privacy. The system automatically adjusts based on user engagement, ensuring that notifications remain valuable rather than becoming annoying.

# ITT626

# travelbuddy
TravelBuddy - Group Trip Planning and Expense Management App
Hi everyone,

Before starting development, please follow these rules to avoid Git conflicts.

### 1. Clone the Repository

After accepting the GitHub invitation, run:

```bash
git clone https://github.com/rajasyahirahaqila/travelbuddy.git
cd travelbuddy
```

### 2. Open the Project

You can use either:

* Android Studio
* VS Code

Both are fine.

### 3. Always Pull Before Working

Every time before you start coding:

```bash
git pull origin main
```

This ensures you have the latest code.

### 4. Work Only on Your Assigned Screens

Please avoid editing another person's screen unless discussed first.

### 5. Before Pushing

Run:

```bash
git pull origin main
```

If there are no conflicts:

```bash
git add .
git commit -m "Describe your changes"
git push origin main
```

Example:

```bash
git commit -m "Added trip dashboard UI"
```

### 6. Important Shared Files

Please inform the group before modifying:

* pubspec.yaml
* lib/main.dart

These files can easily cause merge conflicts.

### 7. Commit Frequently

Good:

```bash
git commit -m "Added login screen UI"
git commit -m "Added trip creation form"
```

Bad:

```bash
git commit -m "Finished everything"
```

### 8. If Push Is Rejected

Run:

```bash
git pull origin main
```

Resolve any conflicts if needed, then:

```bash
git push origin main
```

### 9. Do Not Delete Files

If you're unsure whether a file is being used, ask in the group first.

### 10. Keep the Project Running

Before pushing, make sure:

```bash
flutter run
```

works without errors.

This helps prevent broken code from being pushed to the repository.

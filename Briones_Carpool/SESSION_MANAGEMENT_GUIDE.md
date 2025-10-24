# 🔐 Session Management Guide

## Why Am I Seeing Profile Setup Without Signing Up?

Supabase **automatically persists user sessions** across app launches. This means:
- When you signed up previously, the session was saved
- The app remembers you're logged in
- It takes you directly to profile setup (if incomplete) or main app (if complete)

This is **normal behavior** and how most modern apps work!

---

## 🚪 How to Sign Out

### **Option 1: Use the Sign Out Button (Added)**

I've added a **Sign Out button** in the top-right of the Profile Setup screen:

1. **Run the app**
2. **You'll see Profile Setup** (because you have an active session)
3. **Tap "Sign Out"** in the top-right corner
4. **You'll be taken back** to the landing page

### **Option 2: Clear App Data (Manual)**

If you want to completely reset:

1. **Delete the app** from simulator/device
2. **Clean build folder** (Shift + Cmd + K)
3. **Rebuild and run**

---

## 📱 Normal App Flow

### **First Time User:**
```
1. Landing Page (ContentView)
   ↓
2. Sign Up
   ↓
3. Profile Setup (3 steps)
   ↓
4. Main App
```

### **Returning User (Session Exists):**
```
1. App Launch
   ↓
2. Check Session (automatic)
   ↓
3a. If Profile Incomplete → Profile Setup
3b. If Profile Complete → Main App
```

### **Signed Out User:**
```
1. App Launch
   ↓
2. No Session Found
   ↓
3. Landing Page
```

---

## 🔧 Session States

### **isAuthenticated = false**
- No user session
- Shows: **Landing Page**
- User needs to sign in/up

### **isAuthenticated = true, isProfileCompleted = false**
- User is logged in
- Profile not completed
- Shows: **Profile Setup**

### **isAuthenticated = true, isProfileCompleted = true**
- User is logged in
- Profile completed
- Shows: **Main App**

---

## 💡 Understanding Session Persistence

### **Why Sessions Persist:**
- Better user experience
- Users don't need to log in every time
- Industry standard (like Instagram, Facebook, etc.)

### **How Supabase Stores Sessions:**
- Securely stored in device keychain
- Includes access token and refresh token
- Automatically refreshed when expired

### **When Sessions Clear:**
- User explicitly signs out
- Token expires and can't refresh
- App is deleted
- User clears app data

---

## 🧪 Testing Different Scenarios

### **Test Sign Up Flow:**
1. **Sign out** (use the button)
2. **Go to Sign Up**
3. **Create new account**
4. **Complete profile setup**

### **Test Sign In Flow:**
1. **Sign out**
2. **Go to Sign In**
3. **Enter credentials**
4. **Should go to main app** (if profile complete)

### **Test Session Persistence:**
1. **Close the app** (don't sign out)
2. **Reopen the app**
3. **Should stay logged in**

### **Test Profile Incomplete:**
1. **Sign up** but don't complete profile
2. **Close app**
3. **Reopen app**
4. **Should go to profile setup**

---

## 🔐 Security Notes

### **Sessions Are Secure:**
- ✅ Stored in device keychain
- ✅ Encrypted
- ✅ Not accessible by other apps
- ✅ Cleared on sign out

### **Best Practices:**
- Always provide sign out option
- Handle session expiration gracefully
- Refresh tokens automatically
- Clear sensitive data on sign out

---

## 🎯 What I Added

### **Sign Out Button in Profile Setup:**

```swift
// Top-right corner of Profile Setup
HStack {
    Spacer()
    Button(action: {
        Task {
            try? await supabaseService.signOut()
        }
    }) {
        HStack(spacing: 4) {
            Image(systemName: "rectangle.portrait.and.arrow.right")
            Text("Sign Out")
        }
        .font(.caption)
        .foregroundColor(.red)
        .padding(8)
    }
}
```

### **SignOut Function (Already Existed):**

```swift
func signOut() async throws {
    try await client.auth.signOut()
    await MainActor.run {
        self.currentUser = nil
        self.isAuthenticated = false
        self.isProfileCompleted = false
    }
}
```

---

## 📋 Quick Reference

| Scenario | What You See | Why |
|----------|-------------|-----|
| First launch, no account | Landing Page | No session exists |
| After sign up, profile incomplete | Profile Setup | Session exists, profile needed |
| After profile complete | Main App | Session + profile complete |
| Reopen app (logged in) | Main App | Session persisted |
| After sign out | Landing Page | Session cleared |

---

## 🚀 Next Steps

1. **Build and run** the app
2. **You'll see Profile Setup** (active session)
3. **Tap "Sign Out"** in top-right
4. **Now you're at Landing Page**
5. **Test sign up/sign in flows**

The sign out button is **temporary for testing**. In production, you'd have it in:
- Settings/Profile screen
- Account menu
- Side drawer/menu

---

## ✅ Summary

- ✅ Session persistence is **normal and expected**
- ✅ Added **Sign Out button** for easy testing
- ✅ You can now **test all flows**
- ✅ Sessions are **secure and encrypted**
- ✅ This is **industry standard behavior**

Your app is working correctly! The session management is functioning as designed. 🎉

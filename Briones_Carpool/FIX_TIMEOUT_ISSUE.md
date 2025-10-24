# 🔧 Fix Network Timeout Issue

## 🐛 The Problem

Your app is timing out when trying to connect to Supabase:
```
Error Domain=NSURLErrorDomain Code=-1001 "The request timed out."
```

This means the app can't reach your Supabase server.

---

## ✅ Quick Fixes (Try in Order)

### 1. Check Internet Connection (Most Common)

**For Simulator:**
- Make sure your Mac has internet connection
- Try opening Safari on your Mac and visit `https://ctzuqgvlgtlhhfjzbuhk.supabase.co`
- If it doesn't load, there's a network issue

**For Physical Device:**
- Make sure your iPhone/iPad has WiFi or cellular data
- Try opening Safari on the device and visit a website

### 2. Restart Simulator/Device

**For Simulator:**
```bash
# Stop the simulator
# In Xcode: Product → Stop (Cmd + .)

# Then in Terminal:
xcrun simctl shutdown all
xcrun simctl erase all

# Restart Xcode and run again
```

**For Physical Device:**
- Restart your iPhone/iPad
- Make sure it's on the same network as your Mac

### 3. Check Supabase Project Status

1. Open your Supabase Dashboard in a browser
2. Check if your project is active (not paused)
3. Go to **Settings → API** and verify:
   - Project URL: `https://ctzuqgvlgtlhhfjzbuhk.supabase.co`
   - Anon key is correct

### 4. Add Network Permissions (iOS 14+)

Your app might need local network permissions. Add this to your `Info.plist`:

**Location:** `Briones_Carpool/Info.plist`

Add these keys:
```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <false/>
    <key>NSExceptionDomains</key>
    <dict>
        <key>supabase.co</key>
        <dict>
            <key>NSExceptionAllowsInsecureHTTPLoads</key>
            <false/>
            <key>NSIncludesSubdomains</key>
            <true/>
            <key>NSExceptionRequiresForwardSecrecy</key>
            <true/>
            <key>NSExceptionMinimumTLSVersion</key>
            <string>TLSv1.2</string>
        </dict>
    </dict>
</dict>
```

### 5. Increase Timeout Duration

Add a custom timeout to the Supabase client. Update `SupabaseService.swift`:

```swift
private init() {
    // Configure URLSession with longer timeout
    let configuration = URLSessionConfiguration.default
    configuration.timeoutIntervalForRequest = 30  // 30 seconds
    configuration.timeoutIntervalForResource = 60 // 60 seconds
    
    self.client = SupabaseClient(
        supabaseURL: supabaseURL,
        supabaseKey: supabaseKey,
        options: SupabaseClientOptions(
            db: SupabaseClientOptions.DatabaseOptions(),
            auth: SupabaseClientOptions.AuthOptions(),
            global: SupabaseClientOptions.GlobalOptions(
                session: URLSession(configuration: configuration)
            )
        )
    )
    
    // Check if user is already logged in
    Task {
        await checkAuthStatus()
    }
}
```

---

## 🧪 Test Network Connectivity

### Quick Test in Terminal:

```bash
# Test if you can reach Supabase
curl -I https://ctzuqgvlgtlhhfjzbuhk.supabase.co/auth/v1/health

# Should return HTTP 200 OK
```

If this fails, you have a network connectivity issue.

---

## 🔍 Common Causes

### 1. **Simulator Network Issues**
- Simulator sometimes loses network connection
- **Fix:** Restart simulator or use a physical device

### 2. **Firewall/VPN Blocking**
- Corporate firewall or VPN might block Supabase
- **Fix:** Disable VPN or check firewall settings

### 3. **Supabase Project Paused**
- Free tier projects pause after inactivity
- **Fix:** Check Supabase dashboard, unpause project

### 4. **DNS Issues**
- DNS can't resolve supabase.co domain
- **Fix:** Change DNS to 8.8.8.8 (Google DNS)

### 5. **Slow Internet Connection**
- Connection is too slow, causing timeout
- **Fix:** Use faster internet or increase timeout

---

## 🚀 Recommended Solution

**Try this first (easiest):**

1. **Stop the app** (Cmd + .)
2. **Quit Simulator** (Cmd + Q on Simulator)
3. **In Terminal, run:**
   ```bash
   # Test Supabase connectivity
   curl https://ctzuqgvlgtlhhfjzbuhk.supabase.co/auth/v1/health
   ```
4. **If curl works**, restart Xcode and try again
5. **If curl fails**, check your internet connection

---

## 📱 Alternative: Test on Physical Device

If simulator keeps having issues:

1. **Connect your iPhone/iPad** via USB
2. **Select your device** in Xcode (top toolbar)
3. **Run the app** (Cmd + R)
4. Physical devices usually have better network connectivity

---

## ⚡ Quick Workaround: Use Mobile Hotspot

If you're on a restricted network:

1. **Enable hotspot** on your phone
2. **Connect your Mac** to the hotspot
3. **Run the app** again

This bypasses any corporate/school network restrictions.

---

## 🐛 About Other Warnings

The constraint warnings and RTI warnings are **not critical** - they're iOS system warnings that don't affect functionality:

- `NSLayoutConstraint` warnings → iOS keyboard layout issues (harmless)
- `RTIInputSystemClient` warnings → iOS text input system (harmless)
- `CFMessagePort` error → iOS system message (harmless)

**Focus on fixing the timeout issue first.**

---

## ✅ Success Indicators

Once network is working, you should see:
```
✅ Sign up successful for: test@gmail.com
```

Instead of:
```
❌ Sign up error: The request timed out.
```

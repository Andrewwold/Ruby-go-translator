# Swift Language Instructions

## How to Import Libraries

In Swift, libraries are imported using the `import` statement. Swift uses Swift Package Manager (SPM) and CocoaPods for dependency management.

### Basic Import Syntax

```swift
import Foundation
import UIKit
import SwiftUI
```

### Importing System Frameworks

```swift
import Foundation      // Core functionality
import UIKit          // iOS UI framework
import SwiftUI        // Modern UI framework
import Combine       // Reactive programming
import CoreData      // Database framework
```

### Swift Package Manager (SPM)

1. **Add package in Xcode**:
   - File → Add Packages...
   - Enter package URL
   - Select version

2. **Package.swift** (for command-line projects):
   ```swift
   // swift-tools-version:5.5
   import PackageDescription
   
   let package = Package(
       name: "MyProject",
       dependencies: [
           .package(url: "https://github.com/Alamofire/Alamofire.git", from: "5.0.0")
       ],
       targets: [
           .target(
               name: "MyProject",
               dependencies: ["Alamofire"])
       ]
   )
   ```

3. **Install dependencies**:
   ```bash
   swift package resolve
   swift package update
   ```

### CocoaPods

1. **Install CocoaPods**:
   ```bash
   sudo gem install cocoapods
   ```

2. **Create Podfile**:
   ```ruby
   platform :ios, '13.0'
   use_frameworks!
   
   target 'MyApp' do
     pod 'Alamofire', '~> 5.0'
     pod 'SwiftyJSON', '~> 4.0'
   end
   ```

3. **Install**:
   ```bash
   pod install
   ```

## 10 Most Common Swift Libraries

### 1. **Alamofire** (HTTP Networking)
- **Purpose**: HTTP networking library
- **Install**: SPM or CocoaPods
- **Use**: API calls, HTTP requests
- **Example**:
  ```swift
  import Alamofire
  
  AF.request("https://api.example.com/users").responseJSON { response in
      print(response.value)
  }
  ```
- **Documentation**: https://github.com/Alamofire/Alamofire

### 2. **SwiftyJSON** (JSON Parsing)
- **Purpose**: JSON handling
- **Install**: SPM or CocoaPods
- **Use**: Easy JSON parsing
- **Example**:
  ```swift
  import SwiftyJSON
  
  let json = JSON(data: dataFromNetworking)
  let name = json["name"].stringValue
  ```
- **Documentation**: https://github.com/SwiftyJSON/SwiftyJSON

### 3. **Kingfisher** (Image Loading)
- **Purpose**: Image downloading and caching
- **Install**: SPM or CocoaPods
- **Use**: Async image loading, caching
- **Example**:
  ```swift
  import Kingfisher
  
  imageView.kf.setImage(with: URL(string: "https://example.com/image.jpg"))
  ```
- **Documentation**: https://github.com/onevcat/Kingfisher

### 4. **SnapKit** (Auto Layout)
- **Purpose**: Auto Layout DSL
- **Install**: SPM or CocoaPods
- **Use**: Programmatic UI layout
- **Example**:
  ```swift
  import SnapKit
  
  view.snp.makeConstraints { make in
      make.center.equalToSuperview()
      make.width.height.equalTo(100)
  }
  ```
- **Documentation**: https://github.com/SnapKit/SnapKit

### 5. **Realm** (Database)
- **Purpose**: Mobile database
- **Install**: SPM or CocoaPods
- **Use**: Local data storage
- **Example**:
  ```swift
  import RealmSwift
  
  let realm = try! Realm()
  try! realm.write {
      realm.add(person)
  }
  ```
- **Documentation**: https://realm.io/docs/swift/latest/

### 6. **RxSwift** (Reactive Programming)
- **Purpose**: Reactive extensions
- **Install**: SPM or CocoaPods
- **Use**: Reactive programming, observables
- **Example**:
  ```swift
  import RxSwift
  
  let observable = Observable.of(1, 2, 3)
  observable.subscribe(onNext: { value in
      print(value)
  })
  ```
- **Documentation**: https://github.com/ReactiveX/RxSwift

### 7. **Firebase** (Backend Services)
- **Purpose**: Backend as a service
- **Install**: SPM or CocoaPods
- **Use**: Authentication, database, analytics
- **Example**:
  ```swift
  import Firebase
  
  FirebaseApp.configure()
  let db = Firestore.firestore()
  ```
- **Documentation**: https://firebase.google.com/docs/ios/setup

### 8. **Lottie** (Animations)
- **Purpose**: Animation library
- **Install**: SPM or CocoaPods
- **Use**: JSON-based animations
- **Example**:
  ```swift
  import Lottie
  
  let animationView = AnimationView(name: "animation")
  animationView.play()
  ```
- **Documentation**: https://github.com/airbnb/lottie-ios

### 9. **PromiseKit** (Promises)
- **Purpose**: Promise/future library
- **Install**: SPM or CocoaPods
- **Use**: Async operations, promises
- **Example**:
  ```swift
  import PromiseKit
  
  firstly {
      fetchUser()
  }.then { user in
      updateUI(user)
  }
  ```
- **Documentation**: https://github.com/mxcl/PromiseKit

### 10. **CryptoSwift** (Cryptography)
- **Purpose**: Cryptographic functions
- **Install**: SPM or CocoaPods
- **Use**: Hashing, encryption
- **Example**:
  ```swift
  import CryptoSwift
  
  let hash = "password".md5()
  let hash = try "password".sha256()
  ```
- **Documentation**: https://github.com/krzyzanowskim/CryptoSwift

## Most Popular Swift Frameworks

### 1. **SwiftUI** (UI Framework)
- **Purpose**: Modern declarative UI framework
- **Best For**: iOS 13+, macOS, watchOS, tvOS
- **Features**: Declarative syntax, live preview, cross-platform
- **Example**:
  ```swift
  import SwiftUI
  
  struct ContentView: View {
      var body: some View {
          Text("Hello, World!")
              .padding()
      }
  }
  ```

### 2. **UIKit** (Traditional UI Framework)
- **Purpose**: iOS UI framework
- **Best For**: iOS applications, complex UIs
- **Features**: Mature, comprehensive, storyboards
- **Example**:
  ```swift
  import UIKit
  
  class ViewController: UIViewController {
      override func viewDidLoad() {
          super.viewDidLoad()
          view.backgroundColor = .white
      }
  }
  ```

### 3. **Vapor** (Server-Side Framework)
- **Purpose**: Web framework for server-side Swift
- **Install**: SPM
- **Best For**: Web APIs, server applications
- **Features**: Async/await, type-safe, high performance
- **Example**:
  ```swift
  import Vapor
  
  let app = Application()
  
  app.get("hello") { req in
      return "Hello, world"
  }
  
  try app.run()
  ```

### 4. **Perfect** (Server Framework)
- **Purpose**: Server-side Swift framework
- **Install**: SPM
- **Best For**: Web applications, APIs
- **Features**: Full-stack, database support
- **Example**:
  ```swift
  import PerfectHTTP
  import PerfectHTTPServer
  
  let server = HTTPServer.Server()
  server.addRoutes(makeRoutes())
  try server.start()
  ```

### 5. **Combine** (Reactive Framework)
- **Purpose**: Reactive programming framework
- **Best For**: Data flow, async operations
- **Features**: Built-in, publishers, subscribers
- **Example**:
  ```swift
  import Combine
  
  let publisher = Just("Hello")
  publisher.sink { value in
      print(value)
  }
  ```

## Dependency Management

### Swift Package Manager (Recommended)

**Package.swift**:
```swift
dependencies: [
    .package(url: "https://github.com/Alamofire/Alamofire.git", from: "5.0.0")
]
```

**In Xcode**:
- File → Add Packages...
- Enter GitHub URL
- Select version

### CocoaPods

**Podfile**:
```ruby
platform :ios, '13.0'
use_frameworks!

target 'MyApp' do
  pod 'Alamofire', '~> 5.0'
end
```

**Commands**:
```bash
pod install
pod update
pod repo update
```

### Carthage

**Cartfile**:
```
github "Alamofire/Alamofire" ~> 5.0
```

**Commands**:
```bash
carthage update
carthage build
```

## Project Structure

```
MyApp/
├── MyApp.xcodeproj
├── MyApp/
│   ├── AppDelegate.swift
│   ├── ViewController.swift
│   ├── Models/
│   ├── Views/
│   ├── ViewModels/
│   └── Services/
├── Podfile              # CocoaPods
└── Package.swift        # SPM
```

## Running Swift Applications

### iOS App
```bash
# Open in Xcode
open MyApp.xcodeproj

# Build and run
# Press Cmd+R in Xcode
```

### Command Line
```bash
swift run
swift build
```

### Server-Side (Vapor)
```bash
vapor run
swift run Run
```

## Common Patterns

### HTTP Request
```swift
import Foundation

let url = URL(string: "https://api.example.com")!
let task = URLSession.shared.dataTask(with: url) { data, response, error in
    if let data = data {
        print(String(data: data, encoding: .utf8)!)
    }
}
task.resume()
```

### JSON Decoding
```swift
import Foundation

struct User: Codable {
    let name: String
    let age: Int
}

let jsonData = """
{"name": "Alice", "age": 30}
""".data(using: .utf8)!

let user = try JSONDecoder().decode(User.self, from: jsonData!)
```

### Database (Core Data)
```swift
import CoreData

let context = persistentContainer.viewContext
let entity = NSEntityDescription.entity(forEntityName: "User", in: context)!
let user = NSManagedObject(entity: entity, insertInto: context)
user.setValue("Alice", forKey: "name")
try context.save()
```

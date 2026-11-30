import CoreText
import Foundation
import UIKit

/// Entry point for app-wide setup.
public enum DesignSystem {
    /// Registers the bundled fonts (Archivo Expanded and JetBrains Mono) with the system.
    ///
    /// Call it once at launch, for example in your `App` initialiser. Text styles also call it
    /// on first use, so forgetting it only costs a short delay on the first brand text.
    /// Packages can't use the app's `UIAppFonts` key, which is why this exists.
    public static func registerFonts() {
        FontRegistrar.registerIfNeeded()
    }
}

enum FontRegistrar {
    static let fileNames: [String] = ["ArchivoExpanded-ExtraBold", "ArchivoExpanded-Bold", "JetBrainsMono-SemiBold"]

    /// Runs once per process; Swift initialises static lets lazily and thread-safely.
    private static let registration: Void = {
        for name in fileNames {
            guard let url = Bundle.module.url(forResource: name, withExtension: "ttf", subdirectory: "Fonts") else {
                assertionFailure("MobileDesignSystem: missing font file \(name).ttf")
                continue
            }
            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                // Already registered (for example by a previous call in tests) is fine.
                error?.release()
            }
        }
    }()

    static func registerIfNeeded() {
        _ = registration
    }

    /// Whether a face with this PostScript name is available after registration.
    static func isAvailable(_ postScriptName: String) -> Bool {
        registerIfNeeded()
        return UIFont(name: postScriptName, size: 12) != nil
    }
}

import Foundation
import Supabase

// MARK: - Supabase Configuration
//
// Setup:
// 1. Add SPM dependency: https://github.com/supabase/supabase-swift
// 2. Create Secrets.xcconfig with SUPABASE_URL and SUPABASE_ANON_KEY
// 3. Reference them in Info.plist as $(SUPABASE_URL) and $(SUPABASE_ANON_KEY)
// 4. Or set them directly below for development

enum SeenicEnvironment {
    case development
    case production

    var supabaseURL: URL {
        if let urlString = Bundle.main.infoDictionary?["SUPABASE_URL"] as? String,
           !urlString.isEmpty,
           let url = URL(string: "https://\(urlString)") {
            return url
        }
        return URL(string: "https://uepwsrczfhvxpjssfphu.supabase.co")!
    }

    var supabaseAnonKey: String {
        if let key = Bundle.main.infoDictionary?["SUPABASE_ANON_KEY"] as? String,
           !key.isEmpty {
            return key
        }
        return "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVlcHdzcmN6Zmh2eHBqc3NmcGh1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzU2Njk3NDQsImV4cCI6MjA5MTI0NTc0NH0.bLtBA861D2BJPZXfibQKdEVHU0j_vD9KLnwCXnb3a_E"
    }
}

final class SupabaseClientManager {
    static let shared = SupabaseClientManager()

    let environment: SeenicEnvironment = .development

    lazy var client: SupabaseClient = {
        SupabaseClient(
            supabaseURL: environment.supabaseURL,
            supabaseKey: environment.supabaseAnonKey
        )
    }()

    private init() {}
}

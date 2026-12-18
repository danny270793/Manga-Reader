import Foundation

/// Localized string for `key`, read from the app's String Catalog.
/// `args` fill `%1$@`, `%2$@`… in order.
func L(_ key: String, _ args: Any...) -> String {
  let format = Bundle.main.localizedString(forKey: key, value: key, table: nil)
  guard !args.isEmpty else { return format }
  return String(format: format, locale: .current, arguments: args.map { "\($0)" as NSString })
}

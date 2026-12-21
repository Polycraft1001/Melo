import Foundation
import Observation

/// Search screen: debounced suggestions, results per category, pagination.
@MainActor
@Observable
final class SearchViewModel {
    enum State: Equatable {
 case idle
        case loading
        case loaded
 case empty
        case failed(String)
    }

    var query = "" {
 didSet { if query != oldValue { queryChanged() } }
    }
    var category: SearchCategory = .all {
        didSet { if category != oldValue, !submittedQuery.isEmpty { search(submittedQuery) } }
    }

    private(set) var state: State = .idle
    private(set) var result: SearchResult?
    private(set) var suggestions: [String] = []
    private(set) var isLoadingMore = false
    private(set) var loadMoreFailed = false
    private(set) var submittedQuery = ""
    private(set) var recentSearches: [String]

    var items: [SearchItem] { result?.items ?? [] }
    var canLoadMore: Bool { result?.hasMore == true && !isLoadingMore }
    /// Suggestions are shown while typing, results once a search is submitted.
    var showsSuggestions: Bool { !query.isEmpty && query != submittedQuery }

    @ObservationIgnored private let source: any MusicSourceService
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    @ObservationIgnored private var suggestionTask: Task<Void, Never>?
    @ObservationIgnored private var loadMoreTask: Task<Void, Never>?

    private static let recentsKey = "search.recents"
    static let recentsLimit = 12
    static let suggestionDelay: Duration = .milliseconds(250)

    init(source: any MusicSourceService, defaults: UserDefaults = .standard) {
        self.source = source
 self.defaults = defaults
 recentSearches = defaults.stringArray(forKey: Self.recentsKey) ?? []
    }

    // MARK: - Actions

    func submit() {
 search(query)
    }

    func search(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
 guard !text.isEmpty else { return }
 suggestionTask?.cancel()
 searchTask?.cancel()
 loadMoreTask?.cancel()
        submittedQuery = text
        if query != text { query = text }
 suggestions = []
 rememberSearch(text)

 state = .loading
        isLoadingMore = false
 loadMoreFailed = false
 let category = category
        searchTask = Task { [source] in
     do {
  let page = try await source.search(text, category: category)
  guard !Task.isCancelled else { return }
  self.result = page
  self.state = page.isEmpty ? .empty : .loaded
      // Resolve the top results now: most taps are on the first rows.
      Task { await source.prefetch(page.tracks.prefix(2).map(\.id)) }
     } catch is CancellationError {
     } catch {
  guard !Task.isCancelled else { return }
  self.state = .failed(MusicSourceError.from(error).errorDescription ?? "")
     }
        }
    }

    func retry() {
 search(submittedQuery.isEmpty ? query : submittedQuery)
    }

    /// Called when the last rows appear.
    func loadMoreIfNeeded(currentItem item: SearchItem) {
        guard canLoadMore, !loadMoreFailed, let result,
       let index = result.items.firstIndex(where: { $0.id == item.id }),
       index >= result.items.count - 5 else { return }
 loadMore()
    }

    func loadMore() {
        guard let previous = result, previous.hasMore, !isLoadingMore else { return }
 isLoadingMore = true
 loadMoreFailed = false
 loadMoreTask = Task { [source] in
     defer { self.isLoadingMore = false }
     do {
  let page = try await source.loadMore(after: previous)
  guard !Task.isCancelled, self.result?.query == previous.query,
 self.result?.category == previous.category else { return }
  self.result?.items += page.items
  self.result?.continuation = page.continuation
     } catch {
  if !Task.isCancelled { self.loadMoreFailed = true }
     }
        }
    }

    func clear() {
 searchTask?.cancel()
 suggestionTask?.cancel()
 query = ""
        submittedQuery = ""
        result = nil
        suggestions = []
 state = .idle
    }

    func removeRecent(_ text: String) {
 recentSearches.removeAll { $0 == text }
 defaults.set(recentSearches, forKey: Self.recentsKey)
    }

    func clearRecents() {
 recentSearches = []
        defaults.removeObject(forKey: Self.recentsKey)
    }

    // MARK: - Private

    private func queryChanged() {
        suggestionTask?.cancel()
 let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
 if text.isEmpty {
     suggestions = []
     if submittedQuery.isEmpty == false { submittedQuery = ""; result = nil; state = .idle }
     return
 }
 guard text != submittedQuery else { return }
        suggestionTask = Task { [source] in
     try? await Task.sleep(for: Self.suggestionDelay)
     guard !Task.isCancelled else { return }
     let values = (try? await source.suggestions(for: text)) ?? []
     guard !Task.isCancelled else { return }
     self.suggestions = Array(values.prefix(8))
 }
    }

    private func rememberSearch(_ text: String) {
 recentSearches.removeAll { $0.caseInsensitiveCompare(text) == .orderedSame }
        recentSearches.insert(text, at: 0)
 recentSearches = Array(recentSearches.prefix(Self.recentsLimit))
 defaults.set(recentSearches, forKey: Self.recentsKey)
    }
}

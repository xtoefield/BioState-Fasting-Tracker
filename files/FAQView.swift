//
//  FAQView.swift
//  BioState
//

import SwiftUI

// MARK: - Data Models
struct FAQItem: Identifiable {
    let id = UUID()
    let question: String
    let answer: String
}

struct FAQCategory: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let color: Color
    let items: [FAQItem]
}

// MARK: - FAQ Data
let faqData: [FAQCategory] = [
    FAQCategory(
        title: NSLocalizedString("faq_cat_basics", comment: ""),
        icon: "questionmark.circle.fill",
        color: .blue,
        items: [
            FAQItem(
                question: NSLocalizedString("faq_q_what_is_fasting", comment: ""),
                answer: NSLocalizedString("faq_a_what_is_fasting", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_water_vs_dry", comment: ""),
                answer: NSLocalizedString("faq_a_water_vs_dry", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_who_should_not", comment: ""),
                answer: NSLocalizedString("faq_a_who_should_not", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_break_fast", comment: ""),
                answer: NSLocalizedString("faq_a_break_fast", comment: "")
            ),
        ]
    ),
    FAQCategory(
        title: NSLocalizedString("faq_cat_stages", comment: ""),
        icon: "waveform.path.ecg",
        color: .purple,
        items: [
            FAQItem(
                question: NSLocalizedString("faq_q_anabolic", comment: ""),
                answer: NSLocalizedString("faq_a_anabolic", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_catabolic", comment: ""),
                answer: NSLocalizedString("faq_a_catabolic", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_ketosis", comment: ""),
                answer: NSLocalizedString("faq_a_ketosis", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_autophagy", comment: ""),
                answer: NSLocalizedString("faq_a_autophagy", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_deep_reset", comment: ""),
                answer: NSLocalizedString("faq_a_deep_reset", comment: "")
            ),
        ]
    ),
    FAQCategory(
        title: NSLocalizedString("faq_cat_mind", comment: ""),
        icon: "brain.head.profile",
        color: .indigo,
        items: [
            FAQItem(
                question: NSLocalizedString("faq_q_mental_clarity", comment: ""),
                answer: NSLocalizedString("faq_a_mental_clarity", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_mood", comment: ""),
                answer: NSLocalizedString("faq_a_mood", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_focus", comment: ""),
                answer: NSLocalizedString("faq_a_focus", comment: "")
            ),
        ]
    ),
    FAQCategory(
        title: NSLocalizedString("faq_cat_body", comment: ""),
        icon: "heart.fill",
        color: .red,
        items: [
            FAQItem(
                question: NSLocalizedString("faq_q_weight_loss", comment: ""),
                answer: NSLocalizedString("faq_a_weight_loss", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_muscle_loss", comment: ""),
                answer: NSLocalizedString("faq_a_muscle_loss", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_immune", comment: ""),
                answer: NSLocalizedString("faq_a_immune", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_longevity", comment: ""),
                answer: NSLocalizedString("faq_a_longevity", comment: "")
            ),
        ]
    ),
    FAQCategory(
        title: NSLocalizedString("faq_cat_tips", comment: ""),
        icon: "lightbulb.fill",
        color: .orange,
        items: [
            FAQItem(
                question: NSLocalizedString("faq_q_hunger", comment: ""),
                answer: NSLocalizedString("faq_a_hunger", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_electrolytes", comment: ""),
                answer: NSLocalizedString("faq_a_electrolytes", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_exercise", comment: ""),
                answer: NSLocalizedString("faq_a_exercise", comment: "")
            ),
            FAQItem(
                question: NSLocalizedString("faq_q_sleep", comment: ""),
                answer: NSLocalizedString("faq_a_sleep", comment: "")
            ),
        ]
    ),
]

// MARK: - Main FAQ View
struct FAQView: View {
    @State private var expandedCategories: Set<UUID> = []
    @State private var expandedItems: Set<UUID> = []
    @State private var searchText = ""

    var filteredCategories: [FAQCategory] {
        if searchText.isEmpty { return faqData }
        return faqData.compactMap { cat in
            let items = cat.items.filter {
                $0.question.localizedCaseInsensitiveContains(searchText) ||
                $0.answer.localizedCaseInsensitiveContains(searchText)
            }
            guard !items.isEmpty else { return nil }
            return FAQCategory(title: cat.title, icon: cat.icon, color: cat.color, items: items)
        }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {

                    // Search bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField(NSLocalizedString("faq_search", comment: ""), text: $searchText)
                    }
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    .padding(.horizontal)

                    // Disclaimer banner
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        Text(NSLocalizedString("faq_disclaimer", comment: ""))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(12)
                    .background(Color.orange.opacity(0.08))
                    .cornerRadius(12)
                    .padding(.horizontal)

                    // Category list
                    ForEach(filteredCategories) { category in
                        FAQCategoryCard(
                            category: category,
                            isExpanded: expandedCategories.contains(category.id),
                            expandedItems: $expandedItems,
                            onToggle: {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    if expandedCategories.contains(category.id) {
                                        expandedCategories.remove(category.id)
                                    } else {
                                        expandedCategories.insert(category.id)
                                    }
                                }
                            }
                        )
                        .padding(.horizontal)
                    }

                    Color.clear.frame(height: 30)
                }
                .padding(.top)
            }
            .navigationTitle(NSLocalizedString("tab_faq", comment: ""))
        }
    }
}

// MARK: - Category Card
struct FAQCategoryCard: View {
    let category: FAQCategory
    let isExpanded: Bool
    @Binding var expandedItems: Set<UUID>
    let onToggle: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Header
            Button(action: onToggle) {
                HStack {
                    Image(systemName: category.icon)
                        .foregroundColor(category.color)
                        .font(.title3)
                        .frame(width: 32)

                    Text(category.title)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Spacer()

                    Text("\(category.items.count)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(.systemGray5))
                        .cornerRadius(8)

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.secondary)
                        .font(.caption)
                }
                .padding()
            }

            // Items
            if isExpanded {
                Divider().padding(.horizontal)

                ForEach(category.items) { item in
                    FAQItemRow(
                        item: item,
                        accentColor: category.color,
                        isExpanded: expandedItems.contains(item.id),
                        onToggle: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                if expandedItems.contains(item.id) {
                                    expandedItems.remove(item.id)
                                } else {
                                    expandedItems.insert(item.id)
                                }
                            }
                        }
                    )
                }
            }
        }
        .background(Color(.systemGray6))
        .cornerRadius(16)
    }
}

// MARK: - FAQ Item Row
struct FAQItemRow: View {
    let item: FAQItem
    let accentColor: Color
    let isExpanded: Bool
    let onToggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onToggle) {
                HStack(alignment: .top) {
                    Image(systemName: isExpanded ? "minus.circle.fill" : "plus.circle.fill")
                        .foregroundColor(accentColor)
                        .font(.subheadline)
                        .padding(.top, 2)

                    Text(item.question)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)

                    Spacer()
                }
                .padding(.horizontal)
                .padding(.vertical, 12)
            }

            if isExpanded {
                Text(item.answer)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
                    .padding(.bottom, 14)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()
                .padding(.leading, 44)
        }
    }
}

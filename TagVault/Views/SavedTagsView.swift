import SwiftUI
import UIKit

struct SavedTagsView: View {
    @Environment(TagStore.self) private var tagStore
    @Environment(NFCManager.self) private var nfcManager

    @State private var searchQuery = ""
    @State private var tagToRename: SavedTag?

    private var filteredTags: [SavedTag] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return tagStore.tags }
        return tagStore.tags.filter { tag in
            tag.name.localizedCaseInsensitiveContains(query)
                || (tag.uid?.localizedCaseInsensitiveContains(query) ?? false)
                || tag.chipName.localizedCaseInsensitiveContains(query)
                || tag.ndefPreview.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let feedback = nfcManager.statusFeedback {
                    StatusBannerView(feedback: feedback) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            nfcManager.clearFeedback()
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 6)
                }

                if nfcManager.canRepeatLastWrite, let label = nfcManager.lastRepeatedLabel {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        nfcManager.repeatLastWrite()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                            Text("Повторить NFC: \(label)")
                                .lineLimit(1)
                        }
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(AppTheme.accentSoft)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(AppTheme.accent.opacity(0.35), lineWidth: 1)
                        )
                        .foregroundStyle(AppTheme.cyan)
                    }
                    .buttonStyle(.plain)
                    .disabled(nfcManager.isSessionActive)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                }

                content
            }
            .background(AppTheme.background.ignoresSafeArea())
            .animation(.easeInOut(duration: 0.22), value: nfcManager.statusFeedback)
            .navigationTitle("Мои ключи")
            .navigationBarTitleDisplayMode(.large)
            .searchable(
                text: $searchQuery,
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: "Поиск по названию, UID или NDEF"
            )
            .sheet(item: $tagToRename) { tag in
                RenameTagSheet(tag: tag) { newName in
                    tagStore.rename(id: tag.id, to: newName)
                }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if tagStore.tags.isEmpty {
            emptyState
        } else if filteredTags.isEmpty {
            VStack(spacing: 12) {
                Spacer()
                Image(systemName: "magnifyingglass")
                    .font(.largeTitle)
                    .foregroundStyle(AppTheme.textTertiary)
                Text("Ничего не найдено")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Попробуйте изменить поисковый запрос")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
            }
            .frame(maxWidth: .infinity)
            .padding(24)
        } else {
            List {
                ForEach(filteredTags) { tag in
                    SavedTagRowCard(
                        tag: tag,
                        onClone: {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            nfcManager.startCloning(tag: tag)
                        },
                        onRename: {
                            tagToRename = tag
                        }
                    )
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            withAnimation {
                                tagStore.delete(id: tag.id)
                            }
                        } label: {
                            Label("Удалить", systemImage: "trash")
                        }

                        Button {
                            tagToRename = tag
                        } label: {
                            Label("Имя", systemImage: "pencil")
                        }
                        .tint(AppTheme.accent)
                    }
                    .contextMenu {
                        Button {
                            nfcManager.startCloning(tag: tag)
                        } label: {
                            Label("Клонировать на метку", systemImage: "wave.3.right.circle.fill")
                        }

                        Button {
                            tagToRename = tag
                        } label: {
                            Label("Переименовать", systemImage: "pencil")
                        }

                        if let uid = tag.uid {
                            Button {
                                UIPasteboard.general.string = uid
                            } label: {
                                Label("Скопировать UID", systemImage: "doc.on.doc")
                            }
                        }

                        Divider()

                        Button(role: .destructive) {
                            tagStore.delete(id: tag.id)
                        } label: {
                            Label("Удалить", systemImage: "trash")
                        }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()

            ZStack {
                Circle()
                    .fill(AppTheme.surface)
                    .frame(width: 92, height: 92)
                    .overlay(
                        Circle()
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )

                Image(systemName: "key.horizontal.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(AppTheme.accent)
            }

            VStack(spacing: 8) {
                Text("Нет сохранённых меток")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)

                Text("Отсканируйте NFC-метку на вкладке «Сканер» и нажмите «Сохранить в базу», чтобы хранить UID и копировать NDEF-данные.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

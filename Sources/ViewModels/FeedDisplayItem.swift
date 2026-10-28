enum FeedDisplayItem {
    case header(Unowned<PostViewModel>, PostKind, AsyncImageViewModel)
    case textBlock(PostKind, RichText.FlattenedBlock)
    case mediaGrid(PostKind, MediaGridViewModel)
    case footer(Unowned<PostViewModel>)
}


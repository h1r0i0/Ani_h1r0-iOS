#import "H1R0FeedViewController.h"
#import "LibanixartApi.h"
#import "AppColor.h"

static NSString* FeedText(const std::string& value) {
    return [[NSString alloc] initWithBytes:value.data() length:value.size()
                                  encoding:NSUTF8StringEncoding] ?: @"";
}

static NSDictionary* FeedRow(const anixart::Article::Ptr& article) {
    if (!article || article->is_deleted) return nil;
    NSMutableArray<NSString*>* lines = [NSMutableArray new];
    if (article->payload) {
        for (const auto& block : article->payload->blocks) {
            NSString* text = nil;
            if (auto v = boost::get<anixart::ArticleHeaderBlock::Ptr>(&block); v && *v) {
                text = FeedText((*v)->text);
            } else if (auto v = boost::get<anixart::ArticleParagraphBlock::Ptr>(&block); v && *v) {
                text = FeedText((*v)->text);
            } else if (auto v = boost::get<anixart::ArticleQuoteBlock::Ptr>(&block); v && *v) {
                text = FeedText((*v)->text);
            } else if (auto v = boost::get<anixart::ArticleListBlock::Ptr>(&block); v && *v) {
                for (const auto& item : (*v)->items) {
                    NSString* line = FeedText(item);
                    if (line.length) [lines addObject:[@"• " stringByAppendingString:line]];
                }
            }
            if (text.length) [lines addObject:text];
        }
    }
    NSString* title = article->channel ? FeedText(article->channel->title) :
                        article->author ? FeedText(article->author->username) : @"";
    if (!title.length) title = NSLocalizedString(@"h1r0.feed.title", "");
    NSString* body = [lines componentsJoinedByString:@"\n\n"];
    if (!body.length) body = NSLocalizedString(@"h1r0.feed.open_full", "");
    return @{@"id": @(static_cast<int64_t>(article->id)), @"title": title, @"body": body,
             @"votes": @(article->vote_count)};
}

@interface H1R0FeedViewController ()
@property(nonatomic, strong) NSMutableArray<NSDictionary*>* rows;
@property(nonatomic, strong) NSMutableSet<NSNumber*>* seen;
@property(nonatomic) NSInteger nextPage;
@property(nonatomic) BOOL loading;
@property(nonatomic) BOOL ended;
@property(nonatomic) BOOL failed;
@end

@implementation H1R0FeedViewController
-(void)viewDidLoad {
    [super viewDidLoad];
    self.title = NSLocalizedString(@"h1r0.feed.latest", "");
    self.rows = [NSMutableArray new];
    self.seen = [NSMutableSet new];
    self.tableView.backgroundColor = [AppColorProvider backgroundColor];
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 160;
    self.refreshControl = [UIRefreshControl new];
    [self.refreshControl addTarget:self action:@selector(reloadFeed) forControlEvents:UIControlEventValueChanged];
    [self loadNext];
}
-(void)reloadFeed {
    if (self.loading) { [self.refreshControl endRefreshing]; return; }
    [self.rows removeAllObjects];
    [self.seen removeAllObjects];
    self.nextPage = 0;
    self.ended = NO;
    self.failed = NO;
    [self.tableView reloadData];
    [self loadNext];
}
-(void)loadNext {
    if (self.loading || self.ended) return;
    self.loading = YES;
    self.failed = NO;
    const NSInteger page = self.nextPage;
    __block NSArray<NSDictionary*>* result = nil;
    __block BOOL end = NO;
    [[LibanixartApi sharedInstance] asyncCall:^BOOL(anixart::Api* api) {
        auto pages = api->articles().get_latest_articles(static_cast<int32_t>(page));
        auto articles = pages->get();
        end = articles.empty() || pages->is_end();
        NSMutableArray* items = [NSMutableArray new];
        for (const auto& article : articles) {
            NSDictionary* row = FeedRow(article);
            if (row) [items addObject:row];
        }
        result = [items copy];
        return NO;
    } completion:^(BOOL errored) {
        self.loading = NO;
        [self.refreshControl endRefreshing];
        if (errored || !result) {
            self.failed = YES;
        } else {
            NSUInteger added = 0;
            for (NSDictionary* row in result) {
                NSNumber* identifier = row[@"id"];
                if ([self.seen containsObject:identifier]) continue;
                [self.seen addObject:identifier];
                [self.rows addObject:row];
                added++;
            }
            self.nextPage = page + 1;
            self.ended = end || added == 0;
        }
        [self.tableView reloadData];
    }];
}
-(NSInteger)tableView:(UITableView*)tableView numberOfRowsInSection:(NSInteger)section {
    return self.rows.count + ((self.loading || self.failed || self.rows.count == 0 || !self.ended) ? 1 : 0);
}
-(UITableViewCell*)tableView:(UITableView*)tableView cellForRowAtIndexPath:(NSIndexPath*)indexPath {
    UITableViewCell* cell = [tableView dequeueReusableCellWithIdentifier:@"FeedRow"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"FeedRow"];
    cell.backgroundColor = [AppColorProvider backgroundColor];
    cell.textLabel.numberOfLines = 0;
    cell.detailTextLabel.numberOfLines = 0;
    cell.textLabel.textColor = [AppColorProvider textColor];
    cell.detailTextLabel.textColor = [AppColorProvider textSecondaryColor];
    cell.accessoryType = UITableViewCellAccessoryNone;
    if (indexPath.row >= self.rows.count) {
        cell.textLabel.text = NSLocalizedString(self.loading ? @"h1r0.feed.loading" : self.failed ? @"h1r0.feed.retry" : self.ended ? @"h1r0.feed.empty" : @"h1r0.feed.more", "");
        cell.detailTextLabel.text = nil;
        cell.selectionStyle = self.loading || self.ended ? UITableViewCellSelectionStyleNone : UITableViewCellSelectionStyleDefault;
        return cell;
    }
    NSDictionary* row = self.rows[indexPath.row];
    cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.text = row[@"body"];
    cell.detailTextLabel.numberOfLines = 10;
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    return cell;
}
-(void)tableView:(UITableView*)tableView didSelectRowAtIndexPath:(NSIndexPath*)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.row >= self.rows.count) { [self loadNext]; return; }
    NSDictionary* row = self.rows[indexPath.row];
    // Official public article page; no account token or credentials in the URL.
    NSString* url = [NSString stringWithFormat:@"https://anixart-app.com/article/%@", row[@"id"]];
    UIAlertController* alert = [UIAlertController alertControllerWithTitle:row[@"title"]
        message:NSLocalizedString(@"h1r0.feed.confirm", "") preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:NSLocalizedString(@"h1r0.feed.cancel", "") style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:NSLocalizedString(@"h1r0.feed.open_full", "") style:UIAlertActionStyleDefault handler:^(UIAlertAction* action) {
        [[UIApplication sharedApplication] openURL:[NSURL URLWithString:url] options:@{} completionHandler:nil];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
@end

// WGSettingsViewController.m — 液态玻璃设置页
#import "WGSettingsViewController.h"
#import "WGThemeManager.h"
#import "WGImporter.h"
#import "WGGlassView.h"
#import "WGGlassScope.h"

@interface WGSettingsViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) WGImporter *importer;
@property (nonatomic, strong) UIView *previewIncoming;
@property (nonatomic, strong) UIView *previewOutgoing;
@property (nonatomic, strong) UIView *previewContainer;
@end

@implementation WGSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"WeChatGlass · 液态玻璃";
    self.view.backgroundColor = [UIColor systemBackgroundColor];
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"导入盒子" style:UIBarButtonItemStylePlain
                                        target:self action:@selector(onImport)];
    self.navigationItem.leftBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"关闭" style:UIBarButtonItemStylePlain
                                        target:self action:@selector(onClose)];

    // 顶部预览区：两个玻璃气泡，一眼看出现在的主题长什么样
    UIView *preview = [[UIView alloc] initWithFrame:CGRectZero];
    preview.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:preview];
    self.previewContainer = preview;

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.view addSubview:self.tableView];

    [NSLayoutConstraint activateConstraints:@[
        [preview.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:12],
        [preview.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [preview.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
        [preview.heightAnchor constraintEqualToConstant:110],
        [self.tableView.topAnchor constraintEqualToAnchor:preview.bottomAnchor constant:8],
        [self.tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
    ]];
    [self refreshPreview];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onThemesChanged)
                                                 name:WGThemeListDidChangeNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onThemesChanged)
                                                 name:WGThemeDidChangeNotification object:nil];
}

- (UIView *)makePreviewBubbleWithText:(NSString *)text outgoing:(BOOL)outgoing {
    WGTheme *t = [WGThemeManager shared].currentTheme;
    WGBubbleStyle *style = outgoing ? (t ? t.outgoing : nil) : (t ? t.incoming : nil);
    if (!style) { style = [WGBubbleStyle new]; style.tintColor = outgoing ? [UIColor systemGreenColor] : [UIColor systemBlueColor]; style.tintAlpha = 0.35; style.cornerRadius = 18; }
    WGGlassView *bubble = [WGGlassView glassBubbleViewWithStyle:style isOutgoing:outgoing];
    bubble.translatesAutoresizingMaskIntoConstraints = NO;
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.text = text; label.font = [UIFont systemFontOfSize:15];
    label.textColor = style.textColor ?: [UIColor labelColor];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    [bubble.contentView addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.topAnchor constraintEqualToAnchor:bubble.contentView.topAnchor constant:10],
        [label.bottomAnchor constraintEqualToAnchor:bubble.contentView.bottomAnchor constant:-10],
        [label.leadingAnchor constraintEqualToAnchor:bubble.contentView.leadingAnchor constant:14],
        [label.trailingAnchor constraintEqualToAnchor:bubble.contentView.trailingAnchor constant:-14],
    ]];
    return bubble;
}

- (void)refreshPreview {
    [self.previewIncoming removeFromSuperview]; [self.previewOutgoing removeFromSuperview];
    if (!self.previewContainer) return;
    self.previewIncoming = [self makePreviewBubbleWithText:@"对方发来的消息" outgoing:NO];
    self.previewOutgoing = [self makePreviewBubbleWithText:@"我发出去的消息" outgoing:YES];
    [self.previewContainer addSubview:self.previewIncoming];
    [self.previewContainer addSubview:self.previewOutgoing];
    [NSLayoutConstraint activateConstraints:@[
        [self.previewIncoming.topAnchor constraintEqualToAnchor:self.previewContainer.topAnchor constant:4],
        [self.previewIncoming.leadingAnchor constraintEqualToAnchor:self.previewContainer.leadingAnchor],
        [self.previewOutgoing.topAnchor constraintEqualToAnchor:self.previewIncoming.bottomAnchor constant:10],
        [self.previewOutgoing.trailingAnchor constraintEqualToAnchor:self.previewContainer.trailingAnchor],
        [self.previewOutgoing.bottomAnchor constraintEqualToAnchor:self.previewContainer.bottomAnchor constant:-4],
    ]];
    [self.tableView reloadData];
}

- (void)onThemesChanged { [self refreshPreview]; }
- (void)onClose { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)onImport {
    if (!self.importer) self.importer = [WGImporter new];
    __weak typeof(self) weakSelf = self;
    [self.importer presentImportPickerFromViewController:self completion:^(BOOL success, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf; if (!self) return;
        NSString *msg = success ? @"盒子已导入" : (error ? error.localizedDescription : @"已取消");
        UIAlertController *a = [UIAlertController alertControllerWithTitle:success ? @"导入成功" : @"导入失败"
                                                                   message:msg preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:a animated:YES completion:nil];
    }];
}

#pragma mark - Table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 3; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 1; // 恢复默认
    if (section == 1) return 8; // 细致分类 + 防打架开关
    return [WGThemeManager shared].installedThemes.count;
}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"当前";
    if (section == 1) return @"细致分类 · 防打架（和微信原生玻璃不冲突）";
    return @"已导入的盒子";
}
- (NSArray *)scopeItems {
    WGGlassScope *s = [WGGlassScope shared];
    return @[
        @{@"title": @"液态玻璃总开关", @"key": @"enabled", @"on": @(s.enabled)},
        @{@"title": @"对方气泡", @"key": @"incoming", @"on": @(s.incomingEnabled)},
        @{@"title": @"自己气泡", @"key": @"outgoing", @"on": @(s.outgoingEnabled)},
        @{@"title": @"只给文字气泡（图片/语音不上）", @"key": @"textOnly", @"on": @(s.textOnly)},
        @{@"title": @"跳过已有原生玻璃的地方", @"key": @"excludeNativeGlass", @"on": @(s.excludeNativeGlass)},
        @{@"title": @"跳过导航栏 / TabBar / 输入框", @"key": @"excludeChrome", @"on": @(s.excludeNavigationBar)},
        @{@"title": @"跳过系统消息（时间/撤回提示）", @"key": @"excludeSystem", @"on": @(s.excludeSystemMessages)},
        @{@"title": @"只在聊天页生效", @"key": @"chatOnly", @"on": @(s.chatOnly)},
    ];
}
- (void)onScopeSwitch:(UISwitch *)sw {
    WGGlassScope *s = [WGGlassScope shared];
    NSString *key = self.scopeItems[sw.tag][@"key"];
    if ([key isEqualToString:@"enabled"]) s.enabled = sw.on;
    else if ([key isEqualToString:@"incoming"]) s.incomingEnabled = sw.on;
    else if ([key isEqualToString:@"outgoing"]) s.outgoingEnabled = sw.on;
    else if ([key isEqualToString:@"textOnly"]) s.textOnly = sw.on;
    else if ([key isEqualToString:@"excludeNativeGlass"]) s.excludeNativeGlass = sw.on;
    else if ([key isEqualToString:@"excludeChrome"]) { s.excludeNavigationBar = sw.on; s.excludeTabBar = sw.on; s.excludeInputBar = sw.on; }
    else if ([key isEqualToString:@"excludeSystem"]) s.excludeSystemMessages = sw.on;
    else if ([key isEqualToString:@"chatOnly"]) s.chatOnly = sw.on;
    [s save];
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"c"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"c"];
    if (ip.section == 0) {
        WGTheme *cur = [WGThemeManager shared].currentTheme;
        cell.textLabel.text = cur ? [NSString stringWithFormat:@"正在用：%@", cur.name] : @"正在用：微信默认";
        cell.detailTextLabel.text = @"点下面任意盒子切换，点这里恢复默认";
        cell.accessoryType = UITableViewCellAccessoryNone;
    } else if (ip.section == 1) {
        NSDictionary *item = self.scopeItems[ip.row];
        cell.textLabel.text = item[@"title"];
        cell.detailTextLabel.text = @"";
        UISwitch *sw = [[UISwitch alloc] init];
        sw.on = [item[@"on"] boolValue];
        sw.tag = ip.row;
        [sw addTarget:self action:@selector(onScopeSwitch:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        return cell;
    } else {
        WGTheme *t = [WGThemeManager shared].installedThemes[ip.row];
        cell.textLabel.text = t.name;
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", t.kind == WGThemeKindTheme ? @"主题盒子" : @"气泡盒子", t.author ?: @"未知作者"];
        cell.accessoryType = ([WGThemeManager shared].currentTheme == t) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    }
    return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tableView deselectRowAtIndexPath:ip animated:YES];
    if (ip.section == 0) { [[WGThemeManager shared] applyTheme:nil]; return; }
    if (ip.section == 1) return;
    WGTheme *t = [WGThemeManager shared].installedThemes[ip.row];
    [[WGThemeManager shared] applyTheme:t];
}
- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)ip { return ip.section == 2; }
- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)s forRowAtIndexPath:(NSIndexPath *)ip {
    if (s == UITableViewCellEditingStyleDelete) {
        [[WGThemeManager shared] deleteTheme:[WGThemeManager shared].installedThemes[ip.row]];
    }
}
@end

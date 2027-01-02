using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Linq;
using System.Text;
using System.Xml.Linq;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Win32;

sealed class InstallerWindow : Form {
    readonly string setup;
    readonly ComboBox paths = new ComboBox();
    readonly Label status = new Label();
    readonly Label detail = new Label();
    readonly ProgressBar progress = new ProgressBar();
    readonly Button browse, scan, install, remove, manage;
    readonly Color ink = Color.FromArgb(33,46,46);
    readonly Color red = Color.FromArgb(159,56,40);
    readonly Button changes;
    readonly Label resources = new Label();
    bool busy, ready;
    internal const string Release = "1.2.39";

    public InstallerWindow(string executable) {
        setup = executable;
        Text = Setup.ModName + " · 只狼 Mod 安装器";
        Font = new Font("Microsoft YaHei UI",10);
        AutoScaleMode = AutoScaleMode.None;
        ClientSize = new Size(690,500);
        StartPosition = FormStartPosition.CenterScreen;
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        ShowIcon = false;
        BackColor = Color.FromArgb(248,246,240);
        ForeColor = ink;
        DoubleBuffered = true;

        var banner = new Panel { Bounds = new Rectangle(0,0,690,108), BackColor = ink };
        banner.Paint += PaintBanner;
        Controls.Add(banner);
        var caption = new Label { Text="游戏程序", Bounds=new Rectangle(30,130,200,24),
            Font=new Font(Font,FontStyle.Bold) };
        Controls.Add(caption);
        paths.SetBounds(32,163,522,32);
        paths.DropDownStyle = ComboBoxStyle.DropDownList;
        paths.DropDownWidth = Math.Min(950,Screen.PrimaryScreen.WorkingArea.Width-80);
        paths.AccessibleName = "只狼游戏程序";
        paths.SelectedIndexChanged += async delegate { if (!busy) await Execute("check"); };
        Controls.Add(paths);
        browse = AddButton("浏览…",566,160,92,34,false);
        browse.Click += Browse;
        status.SetBounds(48,230,596,26);
        status.Font = new Font(Font,FontStyle.Bold);
        detail.SetBounds(48,263,596,56);
        detail.ForeColor = Color.FromArgb(75,84,81);
        detail.AutoEllipsis = true;
        status.UseMnemonic = detail.UseMnemonic = false;
        status.BackColor = detail.BackColor = Color.FromArgb(237,235,227);
        Controls.AddRange(new Control[]{status,detail});
        resources.SetBounds(48,325,596,34);
        resources.BackColor=status.BackColor;
        resources.ForeColor=ink;
        resources.Font=new Font(Font,FontStyle.Bold);
        resources.UseMnemonic=false;
        Controls.Add(resources);
        progress.SetBounds(32,365,626,4);
        progress.Style = ProgressBarStyle.Marquee;
        progress.Visible = false;
        Controls.Add(progress);
        scan = AddButton("重新检测",32,395,103,40,false);
        changes = AddButton("改动公告",145,395,103,40,false);
        manage = AddButton("Mod 管理",258,395,121,40,false);
        remove = AddButton("卸载",389,395,103,40,false);
        install = AddButton("安装 / 更新",502,395,156,40,true);
        Controls.Add(new Label { Text=Setup.ModName+"  v"+Release+"      ·      安装或卸载前请退出只狼",
            ForeColor=Color.FromArgb(90,98,93), Bounds=new Rectangle(30,455,626,26) });
        remove.ForeColor=red;
        changes.Click += delegate {
            MessageBox.Show(this,Setup.ModName+"  v"+Release+"\n\n防反与连招\n左右滑步、翩跹与收刀十字斩可作为防反起手。收刀期间遇到玩家出刀，优先快速十字斩。\n\n翩跹 3061 / 3075\n第二刀结束立即抽签，第四刀前遇到反击仍优先续刀。1 号为 3023 接十字斩，2 号横云，3 号后撤收刀，4 号一文字，5、6 号直接十字斩，7～10 号初始续刀。每次末刀被完美弹反，依次将 7、8、9、10 号改为横云、一文字、3023 接十字斩、后撤收刀。上一签只排除一次。\n\n一文字两连\n超过 3 米时不变招为一文字，也不追加第二刀。3017 起手在 1.3 秒、3010 起手在 1.5 秒，各有 60% 概率追击。第二刀从 3010 的 0.5 秒处开始，最多两连。\n\n开场吐纳\n每场一次，3 秒全程霸体。收气时出现普通柿子的发动特效，每秒恢复最大躯干的 2%，持续 60 秒，不回血。\n\n普通吐纳 3040\n仅保留原生特效。0.168 秒恢复 5% 生命和 10% 架势，2.056 秒恢复 20% 架势，2.216 秒恢复 10% 生命并刷新缓回。此后每 2 秒恢复 1% 生命和 2% 架势，持续 60 秒。生命和躯干均高于 90% 时，常规移动判定固定为 1，继续原逻辑。\n\n回生龙咳 20160\n只狼每次回生，永真有 1/3 的概率龙咳。花瓣出现时扣除最大生命值的 30% 和最大架势值的 60%。生命最低保留 1 点，架势最低为 0。\n\n安装器\n支持多目录管理、独立卸载、魄术链载、按动作合并与中断恢复。\nMod Engine © Katalash", "改动公告");
        };
        scan.Click += async delegate { await Discover(); };
        install.Click += async delegate { await Execute("install"); };
        manage.Click += async delegate { await Manage(false); };
        remove.Click += async delegate { await Manage(true); };
        FormClosing += (sender,e) => { if (busy && e.CloseReason == CloseReason.UserClosing) e.Cancel = true; };
        Shown += async delegate { await Discover(); };
    }

    Button AddButton(string title,int x,int y,int width,int height,bool primary) {
        var button = new Button { Text=title, Bounds=new Rectangle(x,y,width,height),
            FlatStyle=FlatStyle.Flat, BackColor=primary ? red : BackColor,
            ForeColor=primary ? Color.White : ink, Cursor=Cursors.Hand };
        button.FlatAppearance.BorderColor = primary ? red : Color.FromArgb(191,190,178);
        button.FlatAppearance.MouseOverBackColor = primary ? Color.FromArgb(134,43,28) : Color.FromArgb(234,231,222);
        if (primary) button.Font = new Font(Font,FontStyle.Bold);
        Controls.Add(button);
        return button;
    }

    void PaintBanner(object sender,PaintEventArgs e) {
        var g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        using (var sun = new SolidBrush(Color.FromArgb(196,79,51)))
        using (var far = new SolidBrush(Color.FromArgb(63,82,79)))
        using (var near = new SolidBrush(Color.FromArgb(23,36,37)))
        using (var title = new Font("SimSun",36,FontStyle.Bold,GraphicsUnit.Pixel))
        using (var subtitle = new Font("Microsoft YaHei UI",16,GraphicsUnit.Pixel)) {
            g.FillEllipse(sun,551,17,65,65);
            g.FillPolygon(far,new Point[]{new Point(305,108),new Point(407,71),new Point(440,78),
                new Point(514,44),new Point(546,66),new Point(580,72),new Point(654,42),new Point(690,51),new Point(690,108)});
            g.FillPolygon(near,new Point[]{new Point(396,108),new Point(479,85),new Point(513,92),
                new Point(561,70),new Point(611,86),new Point(666,64),new Point(690,69),new Point(690,108)});
            g.DrawString(Setup.ModName,title,Brushes.FloralWhite,26,32);
            g.DrawLine(Pens.DarkGray,307,39,307,70);
            g.DrawString("只狼  Mod 安装器",subtitle,Brushes.FloralWhite,326,43);
        }
    }

    protected override void OnPaint(PaintEventArgs e) {
        base.OnPaint(e);
        using (var panel = new SolidBrush(Color.FromArgb(237,235,227)))
            e.Graphics.FillRectangle(panel,32,216,626,149);
    }

    static List<string> FindGames(string folder) {
        var found = new List<string>();
        Action<string> add = dir => {
            try {
                var file = Path.GetFullPath(Path.Combine(dir,"sekiro.exe"));
                if (File.Exists(file) && !found.Exists(p => String.Equals(p,file,StringComparison.OrdinalIgnoreCase)))
                    found.Add(file);
            } catch (ArgumentException) { }
              catch (IOException) { }
              catch (NotSupportedException) { }
        };
        add(folder);
        const string relative = @"steamapps\common\Sekiro";
        try {
            var steam = Registry.GetValue(@"HKEY_CURRENT_USER\Software\Valve\Steam","SteamPath",null) as string;
            if (!String.IsNullOrWhiteSpace(steam)) {
                add(Path.Combine(steam,relative));
                var vdf = Path.Combine(steam,@"steamapps\libraryfolders.vdf");
                if (File.Exists(vdf)) {
                    foreach (Match item in Regex.Matches(File.ReadAllText(vdf),@"""path""\s+""([^""]+)""")) {
                        var root = item.Groups[1].Value.Replace(@"\\",@"\");
                        if (Path.IsPathRooted(root)) add(Path.Combine(root,relative));
                    }
                }
            }
        } catch (IOException) { }
          catch (UnauthorizedAccessException) { }
          catch (System.Security.SecurityException) { }
          catch (ArgumentException) { }
        foreach (var drive in DriveInfo.GetDrives()) {
            if (drive.DriveType != DriveType.Fixed) continue;
            foreach (var dir in new[]{"Steam","SteamLibrary",@"game\steam",@"Program Files (x86)\Steam"})
                add(Path.Combine(drive.Name,dir,relative));
        }
        return found;
    }

    async Task Discover() {
        var selected = paths.Text;
        SetBusy(true);
        ready=false;
        resources.Text="";
        status.Text = "正在查找 sekiro.exe…";
        detail.Text = "";
        try {
            var list = await Task.Run(() => FindGames(Path.GetDirectoryName(setup)));
            if (File.Exists(selected) && !list.Exists(p => String.Equals(p,selected,StringComparison.OrdinalIgnoreCase)))
                list.Add(selected);
            paths.Items.Clear();
            paths.Items.AddRange(list.ToArray());
            if (list.Count == 0) {
                status.Text = "未找到只狼";
                detail.Text = "点击“浏览”，选择游戏目录中的 sekiro.exe。";
                return;
            }
            paths.SelectedIndex = Math.Max(0,paths.FindStringExact(selected));
        } catch (Exception ex) {
            status.Text = "自动检测失败，请手动浏览";
            detail.Text = ex.Message;
            resources.Text="请处理提示的问题后重新检测。";
            return;
        } finally { SetBusy(false); }
        await Execute("check");
    }

    async void Browse(object sender,EventArgs args) {
        using (var dialog = new OpenFileDialog { Title="选择只狼游戏程序",Filter="只狼|sekiro.exe",RestoreDirectory=true }) {
            if (dialog.ShowDialog(this)!=DialogResult.OK) return;
            if (!String.Equals(Path.GetFileName(dialog.FileName),"sekiro.exe",StringComparison.OrdinalIgnoreCase)) {
                MessageBox.Show(this,"请选择 sekiro.exe","游戏程序");
                return;
            }
            int index = paths.FindStringExact(dialog.FileName);
            if (index < 0) index = paths.Items.Add(dialog.FileName);
            if (index == paths.SelectedIndex) await Execute("check");
            else paths.SelectedIndex = index;
        }
    }

    void SetBusy(bool value) {
        busy = value;
        progress.Visible = value;
        browse.Enabled = scan.Enabled = paths.Enabled = !value;
        bool selected=!value && paths.SelectedIndex>=0;
        install.Enabled=selected && ready;
        manage.Enabled=remove.Enabled=selected;
    }

    // Run each operation in its own process so it has a fresh transaction and working directory.
    string RunCommand(string mode,string folder,string[] targets=null,string token="") {
        var info = new ProcessStartInfo(setup,mode+" \""+folder+"\"") {
            UseShellExecute=false, CreateNoWindow=true, RedirectStandardOutput=true, RedirectStandardError=true,
            StandardOutputEncoding=Encoding.UTF8, StandardErrorEncoding=Encoding.UTF8
        };
        info.EnvironmentVariables["EMMA_SELECTION"]=token;
        if (targets!=null) foreach (var dir in targets) info.Arguments+=" \""+dir+"\"";
        using (var process = Process.Start(info)) {
            var error = process.StandardError.ReadToEndAsync();
            var output = process.StandardOutput.ReadToEnd();
            process.WaitForExit();
            if (process.ExitCode != 0) throw new Exception(error.Result.Trim());
            return output.Trim();
        }
    }

    async Task Manage(bool removing) {
        if (busy || paths.SelectedIndex<0) return;
        string folder=Path.GetDirectoryName(paths.Text);
        SetBusy(true);
        try {
            for (;;) {
                var report=XElement.Parse(await Task.Run(()=>RunCommand("scan",folder)));
                int total=(int)report.Attribute("total");
                string active=(string)report.Attribute("active");
                string mode=null;
                string[] selected=null;
                using (var dlg=new Form {
                    Text=removing ? "卸载 · 选择永真实例" : Setup.ModName+" · Mod 管理",
                    ClientSize=new Size(704,404),BackColor=BackColor,ForeColor=ink,Font=Font,
                    StartPosition=FormStartPosition.CenterParent,FormBorderStyle=FormBorderStyle.FixedDialog,
                    ShowIcon=false,MaximizeBox=false,MinimizeBox=false,AutoScaleMode=AutoScaleMode.None
                }) {
                    var list=new ListView {View=View.Details,CheckBoxes=true,FullRowSelect=true,
                        Bounds=new Rectangle(22,83,660,210),HeaderStyle=ColumnHeaderStyle.Nonclickable,
                        HideSelection=false,ForeColor=ink,BorderStyle=BorderStyle.FixedSingle};
                    list.Columns.Add("Mod 文件夹",262);
                    list.Columns.Add("永真状态",134);
                    list.Columns.Add("版本",115);
                    list.Columns.Add("安装次数",102);
                    foreach (var row in report.Elements("folder")) {
                        var item=list.Items.Add((string)row.Attribute("dir"));
                        var statusText=(string)row.Attribute("status");
                        item.Tag=statusText;
                        foreach (var attr in new[]{"status","version","count"}) item.SubItems.Add((string)row.Attribute(attr));
                        if (String.Equals(item.Text,active,StringComparison.OrdinalIgnoreCase)) item.ForeColor=red;
                        if (removing && total==1 && statusText!="未安装" && statusText!="失联") item.Checked=true;
                    }
                    dlg.Controls.Add(list);
                    dlg.Controls.Add(new Label {Text="当前目录   "+active,Bounds=new Rectangle(22,15,656,27),
                        Font=new Font(Font,FontStyle.Bold),AutoEllipsis=true,UseMnemonic=false});
                    dlg.Controls.Add(new Label {Text="实例 "+total+" 个（含禁用、失联）    ·    升级后累计安装 / 更新 "+(int)report.Attribute("count")+" 次",
                        Bounds=new Rectangle(22,47,514,27)});
                    var all=new CheckBox {Text="全选已安装",Bounds=new Rectangle(550,45,132,29)};
                    all.CheckedChanged+=delegate {
                        foreach (ListViewItem item in list.Items)
                            item.Checked=all.Checked && (string)item.Tag!="未安装" && (string)item.Tag!="失联";
                    };
                    dlg.Controls.Add(all);
                    dlg.Controls.Add(new Label {Text="禁用会还原资源并保留记录。只有启用的目录会在游戏启动时自动合并。",
                        Bounds=new Rectangle(22,302,659,30)});
                    Action<string,string,int,int> add=(action,title,left,width)=>{
                        var b=new Button {Text=title,Bounds=new Rectangle(left,343,width,39),FlatStyle=FlatStyle.Flat,
                            BackColor=action=="install" ? ink : BackColor,
                            ForeColor=action=="install" ? Color.White : action=="uninstall" ? red : ink};
                        b.Click+=delegate {
                            if (action=="scan") { mode=action; dlg.Close(); return; }
                            var rows=list.CheckedItems.Cast<ListViewItem>().ToArray();
                            bool legacy=total==0 && action=="uninstall";
                            if (legacy) selected=new[]{active};
                            else {
                                if (rows.Length==0 || rows.Any(r=>action=="forget" ? (string)r.Tag!="失联" :
                                    (string)r.Tag=="失联" || (action!="install" && (string)r.Tag=="未安装"))) {
                                    MessageBox.Show(dlg,"请勾选适用的目录。失联时请先找回原文件夹。");
                                    return;
                                }
                                selected=rows.Select(r=>r.Text).ToArray();
                            }
                            string hint=legacy ? "没有安装记录。仅清理当前目录里能识别的手动版永真、旧 DLL 及直接链载设置。" :
                                action=="install" ? "更新共享组件，并在所选目录安装或修复永真。同一目录重复安装只算一个实例。" :
                                action=="disable" ? "还原所选目录的资源并保留实例。再次安装即可启用。" :
                                (action=="forget" ? "无法还原失联目录。只在确认原目录已永久删除时继续。\n" :
                                "移除所选目录中的永真改动，启动游戏时不会自动重装。\n")+
                                (selected.Length==total ? "这是最后一批实例，将清理共享组件并还原加载器。" :
                                "将保留共享组件，剩余 "+(total-selected.Length)+" 个实例。旧版首次迁移会更新启动组件。");
                            if (MessageBox.Show(dlg,String.Join("\n",selected)+"\n\n"+hint,title,MessageBoxButtons.OKCancel,
                                MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)!=DialogResult.OK) return;
                            mode=action;
                            dlg.Close();
                        };
                        dlg.Controls.Add(b);
                    };
                    add("scan","重新检测",22,98);
                    add("install","安装 / 更新 / 修复",132,165);
                    add("disable","禁用",309,76);
                    add("forget","清除失联记录",397,132);
                    add("uninstall",total==0 ? "清理手动版" : "卸载所选",541,141);
                    dlg.ShowDialog(this);
                }
                if (mode==null) return;
                if (mode=="scan") continue;
                var result=await Task.Run(()=>RunCommand(mode,folder,selected,(string)report.Attribute("token")));
                MessageBox.Show(this,mode=="install" ? "已安装 / 更新 "+selected.Length+" 个目录。" : result,Setup.ModName);
                break;
            }
        } catch (Exception ex) {
            MessageBox.Show(this,ex.Message,"操作停止",MessageBoxButtons.OK,MessageBoxIcon.Error);
            return;
        } finally { SetBusy(false); }
        await Execute("check");
    }

    async Task Execute(string mode) {
        if (busy || paths.SelectedIndex < 0) return;
        var folder = Path.GetDirectoryName(paths.Text);
        SetBusy(true);
        status.ForeColor = ink;
        ready=false;
        resources.Text="";
        status.Text = mode=="recover" ? "正在恢复备份…" : mode=="check" ? "正在检查游戏资源…" : mode=="install" ? "正在安装《"+Setup.ModName+"》…" : "正在卸载《"+Setup.ModName+"》…";
        detail.Text = "";
        try {
            if (mode=="check" && File.Exists(Path.Combine(folder,@"Emma-backups\pending.xml")) &&
                MessageBox.Show(this,"检测到中断的操作。请退出只狼。现在撤销上次未完成的写入？\n\n"+folder,
                    "恢复中断操作",MessageBoxButtons.OKCancel,MessageBoxIcon.Warning,MessageBoxDefaultButton.Button2)==DialogResult.OK)
                mode="recover";
            var result = await Task.Run(() => RunCommand(mode,folder));
            var lines = result.Split(new[]{'\r','\n'},StringSplitOptions.RemoveEmptyEntries);
            if (mode=="recover" || mode=="uninstall") {
                string message=result;
                if (mode=="recover") message="已恢复中断操作";
                result=await Task.Run(()=>RunCommand("check",folder));
                lines=result.Split(new[]{'\r','\n'},StringSplitOptions.RemoveEmptyEntries);
                status.Text=message+"    ·    "+lines.Last();
            } else status.Text=lines.Last();
            detail.Text=lines[0]+"\r\n"+(mode=="install" ? "已启用游戏启动复查" : lines[4]);
            resources.Text=lines[1]+"       |       "+lines[2]+"       |       "+lines[3];
            ready=true;
            install.Text=lines.Last()=="未安装" ? "安装" : "安装 / 更新";
        } catch (Exception ex) {
            status.ForeColor = red;
            status.Text = ex.Message.Contains("冲突") ? "存在冲突" : mode=="check" ? "预检失败" : "操作失败";
            detail.Text = ex.Message;
            if (mode!="check" || ex.Message.Length>85) MessageBox.Show(this,ex.Message,status.Text,MessageBoxButtons.OK,MessageBoxIcon.Error);
        } finally { SetBusy(false); }
    }
}

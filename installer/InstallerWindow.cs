using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Linq;
using System.Text;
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
    readonly Button browse, scan, install, remove;
    readonly Color ink = Color.FromArgb(33,46,46);
    readonly Color red = Color.FromArgb(159,56,40);
    readonly Button changes;
    readonly Label resources = new Label();
    bool busy, ready;
    internal const string Release = "1.1.7";

    public InstallerWindow(string executable) {
        setup = executable;
        Text = "修罗斩·其一 · 只狼 Mod 安装器";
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
        remove = AddButton("卸载",389,395,103,40,false);
        install = AddButton("安装 / 更新",502,395,156,40,true);
        Controls.Add(new Label { Text="修罗斩·其一  v"+Release+"      ·      安装或卸载前请退出只狼",
            ForeColor=Color.FromArgb(90,98,93), Bounds=new Rectangle(30,455,440,26) });
        remove.ForeColor=red;
        changes.Click += delegate {
            MessageBox.Show(this,"修罗斩·其一  v"+Release+"\n\n防反与连招\n左右滑步、蹁跹与收刀十字斩可作为防反起手。收刀期间遇到玩家出刀，优先快速十字斩。\n\n吐纳 3040\n三秒内依次恢复 5%、5%、10% 生命，同步恢复 10%、10%、15% 躯干。完成后每两秒恢复 1% 生命和躯干，持续 30 秒。生命和躯干均高于 90% 时，常规移动判定固定为 1，继续原逻辑。\n\n安装器\n支持独立安装、魄术链载、按动作合并与中断恢复。\nMod Engine © Katalash", "改动公告");
        };
        scan.Click += async delegate { await Discover(); };
        install.Click += async delegate { await Execute("install"); };
        remove.Click += async delegate {
            if (MessageBox.Show(this,"将卸载修罗斩·其一，并清理可识别的旧版 DLL、手动安装的 AI、动作改动和相关链载设置。\n备份和日志会保留。是否继续？\n\n"+Path.GetDirectoryName(paths.Text),
                "卸载修罗斩·其一",MessageBoxButtons.OKCancel,MessageBoxIcon.Warning,MessageBoxDefaultButton.Button2)==DialogResult.OK)
                await Execute("uninstall");
        };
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
        using (var title = new Font("SimSun",30,FontStyle.Bold))
        using (var subtitle = new Font("Microsoft YaHei UI",12)) {
            g.FillEllipse(sun,551,17,65,65);
            g.FillPolygon(far,new Point[]{new Point(305,108),new Point(407,71),new Point(440,78),
                new Point(514,44),new Point(546,66),new Point(580,72),new Point(654,42),new Point(690,51),new Point(690,108)});
            g.FillPolygon(near,new Point[]{new Point(396,108),new Point(479,85),new Point(513,92),
                new Point(561,70),new Point(611,86),new Point(666,64),new Point(690,69),new Point(690,108)});
            g.DrawString("修罗斩·其一",title,Brushes.FloralWhite,26,29);
            g.DrawLine(Pens.DarkGray,296,39,296,70);
            g.DrawString("只狼  Mod 安装器",subtitle,Brushes.FloralWhite,315,43);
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
        remove.Enabled=selected;
    }

    // Run each operation in its own process so it has a fresh transaction and working directory.
    string RunCommand(string mode,string folder) {
        var info = new ProcessStartInfo(setup,mode+" \""+folder+"\"") {
            UseShellExecute=false, CreateNoWindow=true, RedirectStandardOutput=true, RedirectStandardError=true,
            StandardOutputEncoding=Encoding.UTF8, StandardErrorEncoding=Encoding.UTF8
        };
        using (var process = Process.Start(info)) {
            var error = process.StandardError.ReadToEndAsync();
            var output = process.StandardOutput.ReadToEnd();
            process.WaitForExit();
            if (process.ExitCode != 0) throw new Exception(error.Result.Trim());
            return output.Trim();
        }
    }

    async Task Execute(string mode) {
        if (busy || paths.SelectedIndex < 0) return;
        var folder = Path.GetDirectoryName(paths.Text);
        SetBusy(true);
        status.ForeColor = ink;
        ready=false;
        resources.Text="";
        status.Text = mode=="recover" ? "正在恢复备份…" : mode=="check" ? "正在检查游戏资源…" : mode=="install" ? "正在安装修罗斩·其一…" : "正在卸载修罗斩·其一…";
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

// Native Windows shell for the Mahjongg Flutter web build.
//
// Hosts the unchanged web build (copied to .\web next to the exe) in a
// WebView2 control. The files are served from a virtual https origin so
// CanvasKit/wasm loading and localStorage behave exactly as on the web.
//
// Compiled by windows\build.ps1 with the C# 5 compiler that ships with the
// .NET Framework, so keep to C# 5 syntax (no $"", ?., =>, nameof).

using System;
using System.Diagnostics;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.Reflection;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

[assembly: AssemblyTitle("Mahjongg")]
[assembly: AssemblyProduct("Mahjongg")]
[assembly: AssemblyDescription("Mahjong solitaire: nine boards, five tile sets, and every deal guaranteed solvable.")]
[assembly: AssemblyVersion("1.0.0.1")]
[assembly: AssemblyFileVersion("1.0.0.1")]

namespace Mahjongg
{
    static class Program
    {
        [STAThread]
        static void Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            bool devTools = Array.IndexOf(args, "--devtools") >= 0;
            Application.Run(new MainForm(devTools));
        }
    }

    sealed class MainForm : Form
    {
        const string HostName = "mahjongg.example";
        const string StartUrl = "https://" + HostName + "/index.html";

        // F11 never reaches the form while the page has focus, so the page
        // forwards it to the host.
        const string KeyForwardScript =
            "window.addEventListener('keydown', function (e) {" +
            "  if (e.key === 'F11') { e.preventDefault(); window.chrome.webview.postMessage('toggle-fullscreen'); }" +
            "}, true);";

        static readonly Color Background = Color.FromArgb(0x07, 0x21, 0x1A);

        readonly bool devTools;
        readonly string dataDir;
        readonly string windowFile;
        readonly WebView2 webView;

        bool fullScreen;
        FormWindowState stateBeforeFullScreen;
        Rectangle boundsBeforeFullScreen;

        public MainForm(bool devTools)
        {
            this.devTools = devTools;
            dataDir = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Mahjongg");
            windowFile = Path.Combine(dataDir, "window.txt");

            Text = "Mahjongg";
            Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            BackColor = Background;
            MinimumSize = new Size(640, 480);
            StartPosition = FormStartPosition.CenterScreen;
            ClientSize = new Size(1280, 800);
            RestoreWindowPlacement();

            webView = new WebView2();
            webView.Dock = DockStyle.Fill;
            webView.DefaultBackgroundColor = Background;
            Controls.Add(webView);

            Load += async delegate
            {
                try
                {
                    var env = await CoreWebView2Environment.CreateAsync(null, Path.Combine(dataDir, "WebView2"));
                    await webView.EnsureCoreWebView2Async(env);
                    ConfigureWebView(webView.CoreWebView2);
                }
                catch (WebView2RuntimeNotFoundException)
                {
                    MessageBox.Show(this,
                        "Mahjongg needs the Microsoft Edge WebView2 Runtime, which was not found.\n\n" +
                        "Download it from https://go.microsoft.com/fwlink/p/?LinkId=2124703 and try again.",
                        "Mahjongg", MessageBoxButtons.OK, MessageBoxIcon.Error);
                    Close();
                }
                catch (Exception ex)
                {
                    MessageBox.Show(this, "Mahjongg failed to start:\n\n" + ex.Message,
                        "Mahjongg", MessageBoxButtons.OK, MessageBoxIcon.Error);
                    Close();
                }
            };
            FormClosing += delegate { SaveWindowPlacement(); };
        }

        void ConfigureWebView(CoreWebView2 core)
        {
            string webDir = Path.Combine(Path.GetDirectoryName(Application.ExecutablePath), "web");
            if (!File.Exists(Path.Combine(webDir, "index.html")))
                throw new FileNotFoundException("Game files are missing: " + webDir);

            CoreWebView2Settings s = core.Settings;
            s.AreDevToolsEnabled = devTools;
            s.AreDefaultContextMenusEnabled = devTools;
            s.AreBrowserAcceleratorKeysEnabled = devTools;
            s.IsZoomControlEnabled = false;
            s.IsStatusBarEnabled = false;
            s.IsGeneralAutofillEnabled = false;
            s.IsPasswordAutosaveEnabled = false;

            core.SetVirtualHostNameToFolderMapping(HostName, webDir, CoreWebView2HostResourceAccessKind.Deny);
            core.AddScriptToExecuteOnDocumentCreatedAsync(KeyForwardScript);

            core.DocumentTitleChanged += delegate { Text = core.DocumentTitle; };
            core.ContainsFullScreenElementChanged += delegate { SetFullScreen(core.ContainsFullScreenElement); };
            core.WebMessageReceived += delegate(object sender, CoreWebView2WebMessageReceivedEventArgs e)
            {
                if (e.TryGetWebMessageAsString() == "toggle-fullscreen") SetFullScreen(!fullScreen);
            };

            // Keep the game in the window; send any outside links to the default browser.
            core.NavigationStarting += delegate(object sender, CoreWebView2NavigationStartingEventArgs e)
            {
                if (!IsAppUrl(e.Uri)) { e.Cancel = true; OpenExternal(e.Uri); }
            };
            core.NewWindowRequested += delegate(object sender, CoreWebView2NewWindowRequestedEventArgs e)
            {
                e.Handled = true;
                OpenExternal(e.Uri);
            };

            core.Navigate(StartUrl);
        }

        static bool IsAppUrl(string uri)
        {
            Uri u;
            return Uri.TryCreate(uri, UriKind.Absolute, out u)
                && string.Equals(u.Host, HostName, StringComparison.OrdinalIgnoreCase);
        }

        static void OpenExternal(string uri)
        {
            Uri u;
            if (Uri.TryCreate(uri, UriKind.Absolute, out u)
                && (u.Scheme == Uri.UriSchemeHttp || u.Scheme == Uri.UriSchemeHttps || u.Scheme == Uri.UriSchemeMailto))
            {
                try { Process.Start(u.AbsoluteUri); } catch (Exception) { }
            }
        }

        void SetFullScreen(bool on)
        {
            if (on == fullScreen) return;
            fullScreen = on;
            if (on)
            {
                stateBeforeFullScreen = WindowState;
                boundsBeforeFullScreen = WindowState == FormWindowState.Normal ? Bounds : RestoreBounds;
                FormBorderStyle = FormBorderStyle.None;
                WindowState = FormWindowState.Normal;  // re-maximizing borderless covers the taskbar
                WindowState = FormWindowState.Maximized;
            }
            else
            {
                FormBorderStyle = FormBorderStyle.Sizable;
                WindowState = FormWindowState.Normal;
                Bounds = boundsBeforeFullScreen;
                WindowState = stateBeforeFullScreen;
            }
        }

        // window.txt holds "x y width height maximized".
        void RestoreWindowPlacement()
        {
            try
            {
                if (!File.Exists(windowFile)) return;
                string[] p = File.ReadAllText(windowFile).Trim().Split(' ');
                var r = new Rectangle(
                    int.Parse(p[0], CultureInfo.InvariantCulture), int.Parse(p[1], CultureInfo.InvariantCulture),
                    int.Parse(p[2], CultureInfo.InvariantCulture), int.Parse(p[3], CultureInfo.InvariantCulture));
                bool onScreen = false;
                foreach (Screen screen in Screen.AllScreens)
                    if (screen.WorkingArea.IntersectsWith(r)) onScreen = true;
                if (!onScreen || r.Width < MinimumSize.Width || r.Height < MinimumSize.Height) return;

                StartPosition = FormStartPosition.Manual;
                Bounds = r;
                if (p.Length > 4 && p[4] == "1") WindowState = FormWindowState.Maximized;
            }
            catch (Exception) { }  // bad or stale file: fall back to defaults
        }

        void SaveWindowPlacement()
        {
            try
            {
                Rectangle r;
                bool maximized;
                if (fullScreen)
                {
                    r = boundsBeforeFullScreen;
                    maximized = stateBeforeFullScreen == FormWindowState.Maximized;
                }
                else
                {
                    r = WindowState == FormWindowState.Normal ? Bounds : RestoreBounds;
                    maximized = WindowState == FormWindowState.Maximized;
                }
                Directory.CreateDirectory(dataDir);
                File.WriteAllText(windowFile, string.Format(CultureInfo.InvariantCulture,
                    "{0} {1} {2} {3} {4}", r.X, r.Y, r.Width, r.Height, maximized ? 1 : 0));
            }
            catch (Exception) { }
        }
    }
}

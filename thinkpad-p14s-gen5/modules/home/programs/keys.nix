# Terminal cheatsheet command (`keys`)
{ pkgs, lib, ... }:

let
  keymap = import ./hyprland/keymap.nix { inherit lib; };
  # Hyprland sections come from hyprland/keymap.nix (shared with Super+F1
  # and the hyprlock labels); the rest is maintained here.
  keysContent = keymap.cheatsheet + ''


    ━━━━━━━━━━━━━━ XFEED ━━━━━━━━━━━━━━
    Super+R              Show/hide XFeed (pauses while hidden)
    xfeed                Run the feed in the current terminal
    xfeed-toggle         Show/hide the floating XFeed panel
    xfeed-configure      Import local auth_token + ct0 cookies
    xfeed-control status Show enabled/configured/running state
    xfeed-control enable Enable the Super+R panel
    xfeed-control disable Stop panel; preserve session cookies
    xfeed-control purge  Remove cookies, cache, and state
      Inside the panel:
        j / k select post     o/Enter open selected
        Space pause/resume    n next group
        + / - change speed
        r refresh             q close

    ━━━━━━━━━━━━ GHOSTTY ━━━━━━━━━━━━
    Ctrl+Shift+T           New tab
    Ctrl+Shift+W           Close tab or split
    Ctrl+Shift+Right/Left  Next/prev tab
    Ctrl+Shift+1-9         Go to tab 1-9
    Ctrl+Shift+Enter       Split down
    Ctrl+Shift+\           Split right
    Ctrl+Alt+Enter         Split up
    Ctrl+Alt+\             Split left
    Ctrl+Shift+H/J/K/L    Navigate splits
    Ctrl+Alt+H/J/K/L      Resize splits
    Ctrl+Shift+E           Equalize splits
    Ctrl+Shift+C/V         Copy/Paste
    Ctrl+Insert / Shift+Insert Copy/Paste
    Ctrl+Shift+=/-/0       Font size +/-/reset
    Ctrl+Shift+Up/Down     Scroll page up/down
    Ctrl+Shift+Home/End    Scroll top/bottom
    Ctrl+Shift+U           Open screen file
    Ctrl+Shift+R           Reload config (colors, fonts)
    Mouse select           Auto-copy to clipboard

    ━━━━━━━━━━ NEOVIM: ESSENTIALS ━━━━━━━━━━
    Space           Leader key
    Space ?         Show ALL keybinds (WhichKey)
    Space vc        Vim cheatsheet (floating)
    Space vt        Vim tutor
    Space vk        Search all keymaps
    Space vh        Vim help
    jk / kj         Exit insert mode
    Esc             Return to Normal mode
    Space w/q/Q     Save / quit / quit all
    Space Ss / Sl   Restore session (this folder / last)

    ━━━━━━━━━━ NEOVIM: NAVIGATION ━━━━━━━━━━
    Space e         File explorer (Neo-tree)
    Space E         Focus explorer
    -               Parent directory (Oil.nvim)
    s               Flash jump (2-3 keys anywhere)
    S               Flash treesitter select
    Space ff        Find file       Space fg  Grep
    Space fb        Buffers         Space fr  Recent
    Space fc        Commands        Space fh  Help
    Space fk        Keymaps         Space fw  Word
    Space fn        Notifications
    Space nh / nd   Notification history / dismiss

    ━━━━━━━━━━ NEOVIM: HARPOON ━━━━━━━━━━
    Space ha        Add file to harpoon
    Space hh        Toggle harpoon menu
    Space h1-h4     Jump to marked file 1-4
    Space hp / hn   Prev / next marked file

    ━━━━━━━━━━ NEOVIM: CODE / LSP ━━━━━━━━━━
    gd  Definition    gD  Declaration
    grr References    gri Implementation
    grt Type def      K   Hover docs
    grn Rename        gra Code action
    Ctrl+S          Signature help (insert mode)
    Space ca        Code action
    Space cr        Rename symbol
    Space cf        Format file
    Space cd        Line diagnostics
    Space cs        Document symbols
    Space cS        Workspace symbols
    [d / ]d         Prev / next diagnostic

    ━━━━━━━━━━ NEOVIM: LSP INFO ━━━━━━━━━━
    Space li        LSP info
    Space lr        LSP restart
    Space ll        LSP log

    ━━━━━━━━━━ NEOVIM: GIT ━━━━━━━━━━
    Space gg        LazyGit
    Space gn        Neogit
    Space gd        Diff view      Space gD  Close diff
    Space gh        File history   Space gH  Branch history
    Space gb        Line blame     Space gp  Preview hunk
    Space gs        Stage hunk     Space gS  Stage buffer
    Space gr        Reset hunk     Space gR  Reset buffer

    ━━━━━━━━━━ NEOVIM: BUFFERS ━━━━━━━━━━
    Space bd        Delete buffer  Space bD  Force delete
    Space bn        Next           Space bp  Previous
    Space bb        Switch other   Space bo  Close others
    Alt+1-9         Go to buffer 1-9

    ━━━━━━━━━━ NEOVIM: SEARCH ━━━━━━━━━━
    Space sr        Search & Replace (Spectre)
    Space sg        Grep (telescope)
    Space sw        Search word    Space sh  Help
    Space sm        Marks          Space sc  Command history
    /text           Search forward   ?text  Backward
    n / N           Next / prev result
    *               Search word under cursor

    ━━━━━━━━━━ NEOVIM: DIAGNOSTICS ━━━━━━━━━━
    Space xx        All diagnostics
    Space xX        Buffer only
    Space xl        Location list
    Space xq        Quickfix list
    Space xt        TODOs

    ━━━━━━━━━━ NEOVIM: AI ━━━━━━━━━━
    Space ac        Toggle AI chat (local LLM)
    Space aa        Actions menu
    Space ai        Inline prompt
    Space ap        Add selection to chat (visual)
    Ctrl+,          Show / hide Claude Code (claude-crew)
    Space af        Same, from normal mode
    Space as        Send selection to Claude (visual)
    Space ab        Add current file to Claude
    Space ay / an   Accept / reject Claude diff

    ━━━━━━━━ NEOVIM: GITHUB (Octo) ━━━━━━━━
    Space opl       List PRs       Space opc  Create PR
    Space oil       List issues    Space oic  Create issue
    Space or        Start review

    ━━━━━━━━━━ NEOVIM: TERMINAL ━━━━━━━━━━
    Space tt        Toggle terminal
    Space tf        Float terminal
    Space th        Horizontal     Space tv  Vertical
    Space t1/t2/t3  Terminal 1 / 2 / 3
    Space ts        Send line or selection to terminal
    Space tg        LazyGit (float terminal)
    Ctrl+H/J/K/L    Leave a terminal to the next window
    Ctrl+Space      Terminal normal mode (scroll, yank; i to type)
    nvim <file>     In a terminal: opens here, no nested Neovim

    ━━━━━━━━━━ NEOVIM: WINDOWS ━━━━━━━━━━
    Ctrl+H/J/K/L    Navigate windows
    Ctrl+Arrows     Resize windows
    Ctrl+W v        Split vertical
    Ctrl+W s        Split horizontal
    Ctrl+W q        Close window/buffer
    Alt+J/K         Move line up/down

    ━━━━━━━━━━ NEOVIM: TABS ━━━━━━━━━━
    Space Tab n     New tab
    Space Tab d     Close tab
    Space Tab ]     Next tab
    Space Tab [     Previous tab

    ━━━━━━━━━━ NEOVIM: UI TOGGLES ━━━━━━━━━━
    Space un        Toggle line numbers
    Space ur        Toggle relative numbers
    Space uw        Toggle word wrap
    Space us        Toggle spell check
    Space uc        Toggle cursor line
    Space ud        Toggle diagnostics
    Space uh        Toggle inlay hints
    Space uo        Toggle code outline

    ━━━━━━━━━━ NEOVIM: FOLDING ━━━━━━━━━━
    zR              Open all folds
    zM              Close all folds
    zK              Peek fold content

    ━━━━━━━━━ NEOVIM: EDITING TIPS ━━━━━━━━━
    ciw  Change word    diw  Delete word
    cc   Change line    dd   Delete line
    yy   Copy line      p    Paste after
    o    New line below O    New line above
    .    Repeat last     u   Undo
    gc   Toggle comment (visual)
    >  / <             Indent right/left (visual)
    v    Select mode    V    Select lines

    ━━━━━━━━━━━━ THEMES ━━━━━━━━━━━━
    theme-switch auto     Theme for the hour (light 07-18, else dark)
    theme-switch keep     Re-apply the current runtime theme
    theme-switch toggle   Swap dark <-> light, no rebuild
    theme-switch day      Runtime light theme, no rebuild
    theme-switch night    Runtime dark theme, no rebuild
    theme-switch status   Show runtime theme
      No automatic day/night switch: login and rebuild
      re-apply the selected theme (theme-selector current)
    theme-selector <name>  Set theme + rebuild
    theme-selector list  List available themes
    theme-selector current  Show active theme
      Themes: ristretto neobrutalist neobrutalist-light
              nord tokyonight catppuccin catppuccin-latte paper

    ━━━━━━━━━━━ SHELL COMMANDS ━━━━━━━━━━━
    rebuild       Rebuild NixOS live (nh os switch .)
    update        Flake update + overlays/skills + switch
    update-overlays Update quick overlays + skills
    update-apps   Overlays/skills; rebuild only if changed
    update-hyprland Update the Hyprland stack + switch
    update-skills Update all agent skill repos
    update-vscode Update VS Code overlay
    update-brave  Update Brave overlay
    update-claude-code Update Claude Code overlay
    update-opencode Update OpenCode overlay
    update-forgecode Update ForgeCode overlay
    update-codex  Update Codex overlay
    update-antigravity-cli Update Antigravity CLI overlay
    update-runpodctl Update RunPod CLI overlay
    update-arkcli Update BytePlus Ark CLI overlay
    update-laravel Update Laravel CLI overlay
    update-pnpm   Update pnpm overlay
    update-llama  Update llama.cpp overlay + rebuild
    update-llama-cpp Alias for update-llama
    secrets       Edit encrypted sops API keys
    secrets-setup Create/edit sops keys helper
    clean         NH garbage collect old generations
    nb / ntest    nh os boot . / nh os test .
    ndiff         nh os build . and show diff
    ll / la       List files (eza)
    cat           bat (syntax highlight)
    y / yy        Yazi; yy keeps the directory on exit
    v / vim       Neovim
    z <dir>       Smart cd (zoxide)
    take <dir>    Create directory and cd into it
    croot         cd to current git repo root
    ~dl / ~dots   Named dirs: Downloads / dotfiles
    Alt+C         Fuzzy cd picker (fzf)
    Ctrl+T        Fuzzy file insert (fzf)
    Ctrl+R        Smart history search (Atuin)
    please        Fix previous failed command
    , <cmd>       Run command from nixpkgs without installing

    ━━━━━━━━━━━━━ VPN ━━━━━━━━━━━━━
    vpn              Toggle VPN (default: Portugal)
    vpn <code>       Connect (pt, fr, us, lt)
    vpn off          Disconnect
    vpn status       Show current status
    vpn list         List available servers
    vpn import       Import configs from ~/dotfiles/vpn/
    vpn reset        Remove all and reimport

    ━━━━━━━━━━ GOOGLE CLOUD ━━━━━━━━━━
    gcp-me           Switch to personal account (default config)
    gcp-work         Switch to work account (GCLOUD_WORK_CONFIG or work)
    gcp-who          Show active account + project
    gcp-list         List all gcloud configurations
    gcp-login        Add a new authenticated account
      First-time config setup:
        gcp-login <email>
        gcloud config configurations create <name>
        gcloud config set account <email>
        gcloud config set project <project-id>

    ━━━━━━━ MALWARE ANALYSIS VM ━━━━━━━
    analysis-vm setup             Create lab networks
    analysis-vm install-remnux    REMnux install guide/import
    analysis-vm install-flare     FLARE-VM install guide
    analysis-vm install-devwin    Dev Windows install guide
    analysis-vm <vm> start        Start VM
    analysis-vm <vm> stop         Graceful shutdown
    analysis-vm <vm> killswitch   Force isolation
    analysis-vm <vm> network-on   Temporary NAT for updates
    analysis-vm <vm> verify       Check isolation
    analysis-vm <vm> snapshot     Create snapshot
    analysis-vm <vm> snapshots    List snapshots
    analysis-vm <vm> restore      Restore snapshot
    analysis-vm <vm> status       VM state + network
      VMs: flare remnux devwin
      malware-vm is alias for analysis-vm flare

    ━━━━━━━━━━ PODMAN/CONTAINERS ━━━━━━━━━━
    podman ps              List containers
    podman ps -a           All (incl. stopped)
    podman images          List images
    podman logs <ctr>      Container logs
    podman build -t x .    Build image
    podman compose up -d   Start services
    podman compose down    Stop services
    podman system prune    Clean unused
    lazydocker             Container TUI

    ━━━━━━━━━━ SECURITY TOOLS ━━━━━━━━━━
    nmap -sV <ip>          Port scan + versions
    wireshark              Packet capture GUI
    aircrack-ng            WiFi audit suite
    hashcat                GPU password cracker
    john                   CPU password cracker
    sqlmap                 SQL injection
    hydra                  Brute force login
    ghidra                 Reverse engineering
    cyberchef              Data analysis (GUI)

    ━━━━━━━━━━━━━ GIT ━━━━━━━━━━━━━
    gs         git status
    ga         git add
    gc         git commit
    gp         git push
    gl         git pull
    gd         git diff
    lazygit    Git TUI

    ━━━━━━━━━━━━ AI/LLM ━━━━━━━━━━━━
    llm "prompt"           Chat with active model
    llm qwythos            Chat with Qwythos 9B v2
    llm mellum             Chat with Mellum2.1 12B MoE coder
    llm bolt               Chat with Nemotron 3.5 Bolt E4B uncensored
    llm ocr <img>          OCR image -> .txt (document to markdown)
    llm ocr <img> "Parse the table in the image into OTSL."   OCR table
    llm local              Start local llama-cpp API (stages Mellum if nothing is staged)
    llm server [model]     Start OpenAI-compatible API server
    llm list               List available models
    llm-switch             Show active model + available
    llm-switch status      Show active model/services
    llm-switch qwythos     Qwythos 9B v2 uncensored research, slow
    llm-switch mellum      Mellum2.1 12B MoE coding, fastest (default, MTP speculative decoding)
    llm-switch bolt        Nemotron 3.5 Bolt E4B uncensored, chat and research
    llm-switch ocr         Xiaomi-OCR-0 0.8B (vision, 1.7GB)
    llm-switch stop        Stop LLM service

    ━━━━━━━━ KALI RED TEAM ━━━━━━━━
    kali start             Start container + shell
    kali net               Start network-tools container
    kali shell             Attach to running container
    kali stop              Stop container
    kali build             Build/rebuild image
    kali status            Show container status
    kali destroy           Remove container (data kept)

    ━━━━━━━━━ CLAUDE CODE ━━━━━━━━━
    /plan              Plan before coding (waits confirm)
    /verify            Full check (build+types+lint+tests)
    /verify quick      Build + types only
    /verify pre-commit Pre-commit checks
    /code-review       Security & quality review
    /build-fix         Fix build errors (one at a time)
    /refactor-clean    Detect & remove dead code safely
    /checkpoint create Named git checkpoint
    /checkpoint verify Compare state to checkpoint
    /save-session      Save session for later resumption
    /resume-session    Resume with full context briefing
    /learn             Extract reusable patterns to skills
    claude / opencode  Through the Headroom proxy (compression) by default
    \claude            Direct session without the proxy (same for \opencode)
    bd init            Enable beads task tracking in the current project
    claude-local       Claude Code on the local model (offline, slow; starts the model itself)
    opencode-local     OpenCode on the local model (starts the model itself)
    claude-mac         Claude Code on the Mac mini model
    claude-glm         Claude Code on Z.AI GLM-5.4 (Coding Plan, sops glm_api_key)
    claude-deep        Claude Code on DeepSeek Flash (API balance, sops deepseek_api_key)
    claude-api         Claude Code billed to the Anthropic API key (sops anthropic_api_key)

    ━━━━━━━━ SANDBOXED AGENTS ━━━━━━━━
    claude-jail        Claude Code in bubblewrap jail
    opencode-jail      OpenCode in bubblewrap jail
    codex-jail         Codex in bubblewrap jail
    forge-jail         ForgeCode in bubblewrap jail
      Jail = network + cwd + agent config only
    claude-crew-tor    claude-crew jail, no network except Tor

    ━━━━━━━━━ FORGECODE ━━━━━━━━━
    forge              Start ForgeCode session
    : <prompt>         Send prompt from ZSH (inline)
    :model             Switch model
    :new               New conversation
    :agent             Pick agent
    :provider-login    Add provider API key
    forge zsh doctor   Check ZSH integration

    ━━━━━━━━━━━━━ NIX ━━━━━━━━━━━━━
    nix search nixpkgs <p> Search packages
    nix shell nixpkgs#<p>  Temp install
    nix run nixpkgs#<p>    Run without install
    nix build .#x          Build without result symlink
    nix build -o result .#x Build and keep result symlink
    nix flake update       Update inputs
    nix flake check        Validate flake
    clean-dotfiles-result-links  Remove stale result links
    nix-tree               Visualize deps

    ━━━━━━━━━ MODERN CLI (Rust) ━━━━━━━━━
    eza / ll / la          Better ls
    bat                    Better cat (syntax)
    fd                     Better find
    rg                     Better grep (ripgrep)
    dust                   Better du (disk usage)
    duf                    Better df (filesystems)
    procs                  Better ps
    btop                   System monitor
    zoxide / z             Smart cd
    atuin                  Better shell history
    carapace               Extra CLI completions
    comma / ,              Run nixpkgs tools on demand

    ━━━━━━━━━━━ DEBUGGING ━━━━━━━━━━━
    gdb                    GNU debugger
    gef                    GDB Enhanced Features
    valgrind               Memory leak detector
    strace                 System call tracer

    ━━━━━━━━━━━━ SYSTEM ━━━━━━━━━━━━
    btop                   System monitor
    audio-restart          Fix audio/headphones
    journalctl -xe         System logs
    systemctl status <s>   Service status
    systemctl --failed     Failed services
    tlp-stat               Battery/power info
    locate <name>          Find files by name (index refreshed 21:15)
    Boot menu              Hold Space at power-on (no timeout)

    ━━━━━━━━━━━━ SCANNER ━━━━━━━━━━━━
    scan-doc               Document A4 -> auto-named TIFF
    scan-doc name.tif      Document, chosen name
    scan-photo             Photo, full A4 area
    scan-photo 50 68       Photo cropped to 50x68 mm
    scan-photo p.tif 50 68 Photo, chosen name + size
    scanimage -L           List detected scanners
    xsane                  GUI frontend (every option)
      Canon LiDE 400; 48-bit colour, 600 dpi, linear gamma
      Bare name -> ~/Pictures/scans/; a path is used as given
      Flatbed only: no negatives or slides (no transparency unit)
      Rotate:  magick in.tif -rotate -90 out.tif
      Rotate:  magick in.tif -rotate 180 out.tif
      Readable copy (for AI or printing):
        magick in.tif -gamma 2.2 -contrast-stretch 0.5%x0.5%
          -resize 2200x -quality 92 read.jpg
      Faint ink: add -channel R -separate before -gamma
      Check depth: identify -verbose f.tif | grep -i depth

    ━━━━━━━━━ STEGANOGRAPHY ━━━━━━━━━
    st3gg encode-cmd -i <img> -t "msg" -o out.png  Hide text
    st3gg decode-cmd -i <img>   Extract hidden data
    st3gg analyze <img>         Detect hidden data
    st3gg-tui               Terminal UI
    st3gg-web               Browser UI
    stegseek <f> <wordlist>     Crack steghide passwords

    ━━━━━━━━━━ SDR / RADIO ━━━━━━━━━━
    sdrpp                  SDR++ receiver (modern UI)
    rtl_test               Test RTL-SDR dongle
    rtl_fm -f 98.5M -M fm  FM radio (98.5 MHz)
    rtl_tcp -a 127.0.0.1   Stream SDR over network
  '';

  keysFile = pkgs.writeText "keys-cheatsheet" keysContent;
  keys-script = pkgs.writeShellScriptBin "keys" "${pkgs.coreutils}/bin/cat ${keysFile}";
in
{
  home.packages = [ keys-script ];
}

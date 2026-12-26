# Hyprland helper scripts.
{ pkgs, hyprlandPkg }:

let
  keymap = import ./keymap.nix { lib = pkgs.lib; };

  # Ferdium sidebar tabs are addressed by their number, as Ctrl+1..9 selects
  # them: "WhatsApp 1" / "whatsapp un" = tab 1, "WhatsApp 2" = tab 2, ...
  voiceFerdiumServices = "the user names the tab by its number: 'WhatsApp 1', 'whatsapp deux', 'le 2', 'o segundo' = tab 2, and so on up to 9; a WhatsApp request without a number means tab 1";

  balancedHyprConfig = "hl.config({ animations = { enabled = true }, misc = { render_unfocused_fps = 10 }, decoration = { blur = { enabled = true, special = false, popups = false }, shadow = { enabled = true, range = 12 }, glow = { enabled = false, range = 6 } } })";
  maxHyprConfig = "hl.config({ animations = { enabled = true }, misc = { render_unfocused_fps = 60 }, decoration = { blur = { enabled = true, special = true, popups = true }, shadow = { enabled = true, range = 20 }, glow = { enabled = true, range = 8 } } })";
  batteryHyprConfig = "hl.config({ animations = { enabled = false }, misc = { render_unfocused_fps = 10 }, decoration = { blur = { enabled = false, special = false, popups = false }, shadow = { enabled = false, range = 12 }, glow = { enabled = false, range = 6 } } })";

  # ── Picture-in-Picture (PiP) generators ──
  # YouTube and Twitch PiP scripts share identical control flow; only the window
  # class, launch URL, special-workspace name, detached geometry and detached
  # opacity differ. These three generators keep the logic in one place. The
  # geometry expressions (e.g. "$((mon_lw / 2 - 5))") are passed as parameters
  # because YouTube uses a dynamic half-screen tile while Twitch uses a fixed
  # 960x540 bottom-left tile.

  # show/hide toggle bound to a hotkey; resets to detached so the opacity daemon takes over.
  mkPipToggle =
    { name, class, url, special, stateFile, opacityDaemon
    , detachW, detachH, detachX, detachY, detachOpacityInactive
    }:
    pkgs.writeShellScriptBin name ''
      CLASS="${class}"
      JQ="${pkgs.jq}/bin/jq"
      STATE_FILE="${stateFile}"

      # Force detached mode: floating PiP tile.
      reset_to_detached() {
        local addr="$1"
        local mon_info mon_x mon_y mon_lw mon_lh mon_top mon_bottom usable_h w h x y
        mon_info=$(hyprctl monitors -j | $JQ '.[] | select(.focused == true)')
        mon_x=$(echo "$mon_info" | $JQ -r '.x')
        mon_y=$(echo "$mon_info" | $JQ -r '.y')
        mon_lw=$(echo "$mon_info" | $JQ -r '.width / .scale | floor')
        mon_lh=$(echo "$mon_info" | $JQ -r '.height / .scale | floor')
        mon_top=$(echo "$mon_info" | $JQ -r '.reserved[1] // 32')
        mon_bottom=$(echo "$mon_info" | $JQ -r '.reserved[3] // 0')
        usable_h=$((mon_lh - mon_top - mon_bottom))
        : "$mon_lw" "$usable_h" # Some generated PiP geometries use only fixed dimensions.
        w=${detachW}
        h=${detachH}
        x=${detachX}
        y=${detachY}
        # Hyprland 0.55 Lua mode: "hyprctl dispatch/--batch" args are parsed as
        # Lua and fail; drive dispatchers via hyprctl eval + hl.dsp instead.
        # The Lua set_prop API has no lock flag; nothing else sets these props.
        hyprctl eval "(function()
          local win = 'address:$addr'
          hl.dispatch(hl.dsp.window.float({ action = 'on', window = win }))
          hl.dispatch(hl.dsp.window.resize({ x = $w, y = $h, window = win }))
          hl.dispatch(hl.dsp.window.move({ x = $x, y = $y, window = win }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'rounding', value = '12' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'border_size', value = '0' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'no_shadow', value = '0' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'opacity', value = '1.0' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'opacity_inactive', value = '${detachOpacityInactive}' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'opacity_override', value = '1' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'opacity_inactive_override', value = '1' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'no_focus', value = '0' }))
        end)()" 2>/dev/null
        echo "detached" > "$STATE_FILE"
      }

      WIN=$(hyprctl clients -j | $JQ -r ".[] | select(.class == \"$CLASS\") | .address" | head -1)

      if [ -z "$WIN" ]; then
        # Not running → launch and pre-clear any stale state (opacity daemon defaults to detached)
        rm -f "$STATE_FILE"
        brave --app=${url} &
        disown
        # Opacity daemon starts with the PiP and exits when it closes
        ${pkgs.lib.getExe opacityDaemon} &
        disown
        exit 0
      fi

      # Check if on special workspace (hidden)
      WS=$(hyprctl clients -j | $JQ -r ".[] | select(.address == \"$WIN\") | .workspace.name")
      if echo "$WS" | ${pkgs.gnugrep}/bin/grep -q "special"; then
        # Hidden → bring back, pin, focus, force detached PiP mode
        WSID=$(hyprctl activeworkspace -j | $JQ -r '.id')
        hyprctl eval "(function()
          local win = 'address:$WIN'
          hl.dispatch(hl.dsp.window.move({ workspace = $WSID, follow = false, window = win }))
          hl.dispatch(hl.dsp.window.pin({ window = win }))
          hl.dispatch(hl.dsp.focus({ window = win }))
        end)()"
        reset_to_detached "$WIN"
      else
        # Visible → unpin, hide to special workspace, clear state
        hyprctl eval "(function()
          local win = 'address:$WIN'
          hl.dispatch(hl.dsp.window.pin({ window = win }))
          hl.dispatch(hl.dsp.window.move({ workspace = 'special:${special}', follow = false, window = win }))
        end)()"
        rm -f "$STATE_FILE"
      fi
    '';

  # immediate attach (mini-player fused with waybar) / detach (floating tile) toggle.
  mkPipDockToggle =
    { name, class, url, stateFile, opacityDaemon
    , attachW, attachH, attachX, attachY
    , detachW, detachH, detachX, detachY, detachOpacityInactive
    }:
    pkgs.writeShellScriptBin name ''
      CLASS="${class}"
      JQ="${pkgs.jq}/bin/jq"
      STATE_FILE="${stateFile}"

      WIN=$(hyprctl clients -j | $JQ -r ".[] | select(.class == \"$CLASS\") | .address" | head -1)

      if [ -z "$WIN" ]; then
        brave --app=${url} &
        disown
        ${pkgs.lib.getExe opacityDaemon} &
        disown
        exit 0
      fi

      # If hidden on special workspace, bring back as PiP first
      WS=$(hyprctl clients -j | $JQ -r ".[] | select(.address == \"$WIN\") | .workspace.name")
      STATE=$(cat "$STATE_FILE" 2>/dev/null || echo "detached")
      if echo "$WS" | ${pkgs.gnugrep}/bin/grep -q "special"; then
        WSID=$(hyprctl activeworkspace -j | $JQ -r '.id')
        hyprctl eval "(function()
          local win = 'address:$WIN'
          hl.dispatch(hl.dsp.window.move({ workspace = $WSID, follow = false, window = win }))
          hl.dispatch(hl.dsp.window.float({ action = 'on', window = win }))
        end)()"
        STATE="detached"
      fi

      # Get focused monitor geometry (logical pixels, scale-aware)
      FOCUSED_MON=$(hyprctl activeworkspace -j | $JQ -r '.monitor')
      MON_INFO=$(hyprctl monitors -j | $JQ ".[] | select(.name == \"$FOCUSED_MON\")")
      MON_X=$(echo "$MON_INFO" | $JQ -r '.x')
      MON_Y=$(echo "$MON_INFO" | $JQ -r '.y')
      MON_LW=$(echo "$MON_INFO" | $JQ -r '.width / .scale | floor')
      MON_LH=$(echo "$MON_INFO" | $JQ -r '.height / .scale | floor')
      MON_TOP=$(echo "$MON_INFO" | $JQ -r '.reserved[1] // 32')
      MON_BOTTOM=$(echo "$MON_INFO" | $JQ -r '.reserved[3] // 0')
      USABLE_H=$((MON_LH - MON_TOP - MON_BOTTOM))

      if [ "$STATE" = "detached" ]; then
        # Attach: floating mini-player 48px below waybar, rounded like the
        # detached tile so the gap reads as intentional
        W=${attachW}
        H=${attachH}
        X=${attachX}
        Y=${attachY}
        hyprctl eval "(function()
          local win = 'address:$WIN'
          hl.dispatch(hl.dsp.window.float({ action = 'on', window = win }))
          hl.dispatch(hl.dsp.window.resize({ x = $W, y = $H, window = win }))
          hl.dispatch(hl.dsp.window.move({ x = $X, y = $Y, window = win }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'rounding', value = '12' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'border_size', value = '0' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'no_shadow', value = '0' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'opacity', value = '1.0' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'opacity_inactive', value = '1.0' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'opacity_override', value = '1' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'opacity_inactive_override', value = '1' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'no_focus', value = '1' }))
        end)()"
        PINNED=$(hyprctl clients -j | $JQ -r ".[] | select(.address == \"$WIN\") | .pinned")
        [ "$PINNED" != "true" ] && hyprctl eval "hl.dispatch(hl.dsp.window.pin({ window = 'address:$WIN' }))"
        echo "attached" > "$STATE_FILE"
      else
        # Detach: floating PiP tile
        W=${detachW}
        H=${detachH}
        X=${detachX}
        Y=${detachY}
        hyprctl eval "(function()
          local win = 'address:$WIN'
          hl.dispatch(hl.dsp.window.float({ action = 'on', window = win }))
          hl.dispatch(hl.dsp.window.resize({ x = $W, y = $H, window = win }))
          hl.dispatch(hl.dsp.window.move({ x = $X, y = $Y, window = win }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'rounding', value = '12' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'border_size', value = '0' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'no_shadow', value = '0' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'opacity', value = '1.0' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'opacity_inactive', value = '${detachOpacityInactive}' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'opacity_override', value = '1' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'opacity_inactive_override', value = '1' }))
          hl.dispatch(hl.dsp.window.set_prop({ window = win, prop = 'no_focus', value = '0' }))
        end)()"
        PINNED=$(hyprctl clients -j | $JQ -r ".[] | select(.address == \"$WIN\") | .pinned")
        [ "$PINNED" != "true" ] && hyprctl eval "hl.dispatch(hl.dsp.window.pin({ window = 'address:$WIN' }))"
        echo "detached" > "$STATE_FILE"
      fi
    '';

  # Smart opacity daemon: transparent when the focused window overlaps the PiP,
  # opaque otherwise. Driven by Hyprland IPC events. Started on demand by the
  # PiP toggle scripts (not at session start) and exits when the PiP window
  # closes, so it never idles in the background.
  mkOpacityDaemon =
    { name, class, stateFile }:
    pkgs.writeShellScriptBin name ''
      exec 9>"''${XDG_RUNTIME_DIR:-/tmp}/${name}.lock"
      ${pkgs.util-linux}/bin/flock -n 9 || exit 0

      PIP_CLASS="${class}"
      JQ="${pkgs.jq}/bin/jq"
      SOCAT="${pkgs.socat}/bin/socat"
      LAST_STATE=""
      ACTIVE_ADDR=""
      PIP_ADDR=""

      # One hyprctl call per event; the active-window address comes from the
      # IPC event payload instead of an extra "hyprctl activewindow" query.
      update_opacity() {
        # Skip when docked to waybar — opacity is locked to 1.0 in attached mode
        local pip_state
        pip_state=$(cat ${stateFile} 2>/dev/null || echo "detached")
        if [ "$pip_state" = "attached" ]; then
          LAST_STATE=""
          return
        fi

        local clients pip_info
        clients=$(hyprctl clients -j)
        pip_info=$(echo "$clients" | $JQ -r "first(.[] | select(.class == \"$PIP_CLASS\")) | \"\(.address) \(.at[0]) \(.at[1]) \(.size[0]) \(.size[1])\"" 2>/dev/null)
        [ -z "$pip_info" ] && return

        local pip_addr yx yy yw yh
        read -r pip_addr yx yy yw yh <<< "$pip_info"
        PIP_ADDR="$pip_addr"

        # PiP itself focused → opaque
        if [ "$pip_addr" = "0x$ACTIVE_ADDR" ]; then
          if [ "$LAST_STATE" != "focused" ]; then
            hyprctl eval "hl.dispatch(hl.dsp.window.set_prop({ window = 'address:$pip_addr', prop = 'opacity_inactive', value = '1.0' }))" 2>/dev/null
            LAST_STATE="focused"
          fi
          return
        fi

        local focused_info
        focused_info=$(echo "$clients" | $JQ -r "first(.[] | select(.address == \"0x$ACTIVE_ADDR\")) | \"\(.at[0]) \(.at[1]) \(.size[0]) \(.size[1])\"" 2>/dev/null)
        [ -z "$focused_info" ] && return

        local fx fy fw fh
        read -r fx fy fw fh <<< "$focused_info"

        # Rectangle overlap test
        local overlap=false
        if (( fx < yx + yw )) && (( fx + fw > yx )) && \
           (( fy < yy + yh )) && (( fy + fh > yy )); then
          overlap=true
        fi

        if [ "$overlap" = "true" ]; then
          # Focused window is under the PiP → very transparent
          if [ "$LAST_STATE" != "transparent" ]; then
            hyprctl eval "hl.dispatch(hl.dsp.window.set_prop({ window = 'address:$pip_addr', prop = 'opacity_inactive', value = '0.4' }))" 2>/dev/null
            LAST_STATE="transparent"
          fi
        else
          # Focused window is elsewhere → fully opaque to keep watching
          if [ "$LAST_STATE" != "opaque" ]; then
            hyprctl eval "hl.dispatch(hl.dsp.window.set_prop({ window = 'address:$pip_addr', prop = 'opacity_inactive', value = '1.0' }))" 2>/dev/null
            LAST_STATE="opaque"
          fi
        fi
      }

      # Listen to Hyprland IPC events
      SOCKET="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"

      $SOCAT -U - "UNIX-CONNECT:$SOCKET" | while read -r line; do
        case "$line" in
          activewindowv2\>\>*)
            ACTIVE_ADDR="''${line#activewindowv2>>}"
            update_opacity
            ;;
          movewindow\>*|openwindow\>*)
            update_opacity
            ;;
          closewindow\>\>*)
            # Zero-cost skip unless the closed window is (or may be) the PiP;
            # PiP gone -> exit, the next toggle launch restarts us
            if [ -z "$PIP_ADDR" ] || [ "0x''${line#closewindow>>}" = "$PIP_ADDR" ]; then
              hyprctl clients -j | $JQ -e ".[] | select(.class == \"$PIP_CLASS\")" > /dev/null || exit 0
              PIP_ADDR=""
            fi
            ;;
        esac
      done
    '';

  # YouTube PiP toggle - launch / show+pin / unpin+hide
  youtube-toggle = mkPipToggle {
    name = "youtube-toggle";
    class = "brave-youtube.com__-Default";
    url = "https://youtube.com/";
    special = "youtube";
    stateFile = "/tmp/youtube-pip-state";
    opacityDaemon = youtube-opacity-daemon;
    # Dynamic half-screen tile, right side.
    detachW = "$((mon_lw / 2 - 5))";
    detachH = "$((usable_h / 2 - 5))";
    detachX = "$((mon_x + mon_lw / 2 + 2))";
    detachY = "$((mon_y + mon_top + usable_h / 2 + 2))";
    detachOpacityInactive = "1.0";
  };

  # Twitch PiP toggle - mirrors youtube-toggle; fixed 960x540 bottom-left tile to
  # avoid overlap with the YouTube PiP, and a dimmer detached opacity.
  twitch-toggle = mkPipToggle {
    name = "twitch-toggle";
    class = "brave-twitch.tv__-Default";
    url = "https://twitch.tv/";
    special = "twitch";
    stateFile = "/tmp/twitch-pip-state";
    opacityDaemon = twitch-opacity-daemon;
    detachW = "960";
    detachH = "540";
    detachX = "$((mon_x + 10))";
    detachY = "$((mon_y + mon_lh - 550))";
    detachOpacityInactive = "0.85";
  };

  # YouTube PiP dock toggle - immediate attach/detach for explicit controls.
  # Attached: 480x270 mini-player centered 48px below waybar (bar is 32px).
  # Detached: dynamic half-screen tile in the bottom-right corner.
  youtube-pip-dock-toggle = mkPipDockToggle {
    name = "youtube-pip-dock-toggle";
    class = "brave-youtube.com__-Default";
    url = "https://youtube.com/";
    stateFile = "/tmp/youtube-pip-state";
    opacityDaemon = youtube-opacity-daemon;
    attachW = "480";
    attachH = "270";
    attachX = "$((MON_X + (MON_LW - 480) / 2))";
    attachY = "$((MON_Y + 80))";
    detachW = "$((MON_LW / 2 - 5))";
    detachH = "$((USABLE_H / 2 - 5))";
    detachX = "$((MON_X + MON_LW / 2 + 2))";
    detachY = "$((MON_Y + MON_TOP + USABLE_H / 2 + 2))";
    detachOpacityInactive = "1.0";
  };

  # Twitch PiP dock toggle - mirrors youtube-pip-dock-toggle; attaches left of
  # centre and detaches to a fixed 960x540 bottom-left tile with dimmer opacity.
  twitch-pip-dock-toggle = mkPipDockToggle {
    name = "twitch-pip-dock-toggle";
    class = "brave-twitch.tv__-Default";
    url = "https://twitch.tv/";
    stateFile = "/tmp/twitch-pip-state";
    opacityDaemon = twitch-opacity-daemon;
    attachW = "480";
    attachH = "270";
    attachX = "$((MON_X + 10))";
    attachY = "$((MON_Y + 80))";
    detachW = "960";
    detachH = "540";
    detachX = "$((MON_X + 10))";
    detachY = "$((MON_Y + MON_LH - 550))";
    detachOpacityInactive = "0.85";
  };

  # PiP dock toggle from MPRIS - double-click guard for accidental clicks.
  # Docks whichever PiP is on screen: visible YouTube first, then visible
  # Twitch, then whichever exists hidden, else launches YouTube.
  pip-dock-toggle = pkgs.writeShellScriptBin "pip-dock-toggle" ''
    CLICK_FILE="''${XDG_RUNTIME_DIR:-/tmp}/pip-dblclick"
    NOW=$(date +%s%3N)
    if [ -f "$CLICK_FILE" ]; then
      LAST=$(cat "$CLICK_FILE")
      # Shell arithmetic evaluates what it reads: digits only.
      case "$LAST" in ""|*[!0-9]*) LAST=0 ;; esac
      DIFF=$((NOW - LAST))
      if [ "$DIFF" -lt 400 ]; then
        rm -f "$CLICK_FILE"
      else
        echo "$NOW" > "$CLICK_FILE"
        exit 0
      fi
    else
      echo "$NOW" > "$CLICK_FILE"
      exit 0
    fi

    JQ="${pkgs.jq}/bin/jq"
    CLIENTS=$(hyprctl clients -j)
    YT_WS=$(echo "$CLIENTS" | $JQ -r 'first(.[] | select(.class == "brave-youtube.com__-Default")) | .workspace.name')
    TW_WS=$(echo "$CLIENTS" | $JQ -r 'first(.[] | select(.class == "brave-twitch.tv__-Default")) | .workspace.name')

    PICK=""
    case "$YT_WS" in ""|special*) ;; *) PICK="youtube" ;; esac
    if [ -z "$PICK" ]; then
      case "$TW_WS" in ""|special*) ;; *) PICK="twitch" ;; esac
    fi
    [ -z "$PICK" ] && [ -n "$YT_WS" ] && PICK="youtube"
    [ -z "$PICK" ] && [ -n "$TW_WS" ] && PICK="twitch"
    [ -z "$PICK" ] && PICK="youtube"

    if [ "$PICK" = "twitch" ]; then
      exec ${twitch-pip-dock-toggle}/bin/twitch-pip-dock-toggle
    fi
    exec ${youtube-pip-dock-toggle}/bin/youtube-pip-dock-toggle
  '';

  # Blue light filter toggle - cycles through temperature levels
  bluelight-toggle = pkgs.writeShellScriptBin "bluelight-toggle" ''
    set -euo pipefail

    STATE_FILE="$HOME/.config/bluelight-state"

    # Read current state (default to off)
    CURRENT=$(cat "$STATE_FILE" 2>/dev/null || echo "off")

    # Temperature levels for eye protection:
    # 5500K = Slight warmth (afternoon sun)
    # 4500K = Warm (sunset)
    # 3500K = Very warm (golden hour)
    # 2500K = Candlelight
    # 2000K = Deep amber (late night)
    # 1500K = Very deep amber (pre-sleep)
    # 1200K = Maximum protection (extreme night mode)
    # 1000K = Ultra deep (absolute minimum)
    case "$CURRENT" in
      off|6500) NEXT="5500"; TEMP=5500; DESC="󰖨  Level 1 (5500K - Afternoon)" ;;
      5500)     NEXT="4500"; TEMP=4500; DESC="󰖨  Level 2 (4500K - Sunset)" ;;
      4500)     NEXT="3500"; TEMP=3500; DESC="󰖨  Level 3 (3500K - Golden hour)" ;;
      3500)     NEXT="2500"; TEMP=2500; DESC="󰖨  Level 4 (2500K - Candlelight)" ;;
      2500)     NEXT="2000"; TEMP=2000; DESC="󱩌  Level 5 (2000K - Late night)" ;;
      2000)     NEXT="1500"; TEMP=1500; DESC="󱩌  Level 6 (1500K - Pre-sleep)" ;;
      1500)     NEXT="1200"; TEMP=1200; DESC="󱩌  Level 7 (1200K - Maximum)" ;;
      1200)     NEXT="1000"; TEMP=1000; DESC="󱩌  Level 8 (1000K - Ultra deep)" ;;
      1000)     NEXT="off";  TEMP=0;    DESC="󰖙  Filter Off" ;;
      *)        NEXT="5500"; TEMP=5500; DESC="󰖨  Level 1 (5500K - Afternoon)" ;;
    esac

    if [ "$NEXT" = "off" ]; then
      ${pkgs.procps}/bin/pkill -TERM hyprsunset 2>/dev/null && sleep 0.2 || true
      ${pkgs.procps}/bin/pkill -KILL hyprsunset 2>/dev/null || true
    else
      # Adjust the running daemon via hyprsunset IPC - kill/restart flashed the
      # screen back to 6500K between levels. Fall back to a fresh daemon when
      # none is running or the socket call fails.
      if ! ${pkgs.procps}/bin/pgrep -x hyprsunset > /dev/null \
        || ! ${hyprlandPkg}/bin/hyprctl hyprsunset temperature $TEMP > /dev/null 2>&1; then
        ${pkgs.procps}/bin/pkill -TERM hyprsunset 2>/dev/null && sleep 0.2 || true
        ${pkgs.procps}/bin/pkill -KILL hyprsunset 2>/dev/null || true
        ${pkgs.hyprsunset}/bin/hyprsunset -t $TEMP &
        disown
      fi
    fi

    echo "$NEXT" > "$STATE_FILE"
    ${pkgs.libnotify}/bin/notify-send -t 2000 "Blue Light Filter" "$DESC" -i "weather-clear-night"
  '';

  # Quick off - instantly disable blue light filter
  bluelight-off = pkgs.writeShellScriptBin "bluelight-off" ''
    ${pkgs.procps}/bin/pkill hyprsunset 2>/dev/null || true
    echo "off" > "$HOME/.config/bluelight-state"
    ${pkgs.libnotify}/bin/notify-send -t 1500 "Blue Light Filter" "󰖙  Disabled" -i "weather-clear"
  '';

  # Auto-enable blue light filter at boot based on time of day
  # Night hours: 20:00-07:00 → auto-enable at 2000K
  bluelight-auto = pkgs.writeShellScriptBin "bluelight-auto" ''
    STATE_FILE="$HOME/.config/bluelight-state"
    HOUR=$(date +%H)

    # Night hours: 20:00 (8pm) to 07:00 (7am)
    if [ "$HOUR" -ge 20 ] || [ "$HOUR" -lt 7 ]; then
      # Check if already running
      if ${pkgs.procps}/bin/pgrep -x hyprsunset > /dev/null; then
        exit 0
      fi

      # Set to 2000K for night mode
      TEMP=2000
      echo "2000" > "$STATE_FILE"
      ${pkgs.hyprsunset}/bin/hyprsunset -t $TEMP &
      disown
    fi
  '';

  # Toggle performance mode - cycles through 3 modes
  # BATTERY SAVER → BALANCED → MAX PERFORMANCE → BATTERY SAVER
  perf-mode = pkgs.writeShellScriptBin "perf-mode" ''
    set -euo pipefail

    STATE_FILE="$HOME/.config/perf-mode-state"

    # Read current state (default to balanced)
    CURRENT=$(cat "$STATE_FILE" 2>/dev/null || echo "balanced")

    case "$CURRENT" in
      battery)
        # Switch to BALANCED (some animations, moderate FPS, auto profile)
        ${hyprlandPkg}/bin/hyprctl eval ${pkgs.lib.escapeShellArg balancedHyprConfig}
        /run/wrappers/bin/sudo -n /run/current-system/sw/bin/game-platform-profile auto 2>/dev/null || true
        echo "balanced" > "$STATE_FILE"
        ${pkgs.libnotify}/bin/notify-send -t 2000 "⚖️ Balanced Mode" "Animations ON, platform profile auto" -i "battery-good"
        ;;
      balanced)
        # Switch to MAX PERFORMANCE (all effects, high FPS, performance profile)
        ${hyprlandPkg}/bin/hyprctl eval ${pkgs.lib.escapeShellArg maxHyprConfig}
        /run/wrappers/bin/sudo -n /run/current-system/sw/bin/game-platform-profile performance 2>/dev/null || true
        echo "max" > "$STATE_FILE"
        ${pkgs.libnotify}/bin/notify-send -t 2000 "🚀 Max Performance" "All effects + performance profile" -i "video-display"
        ;;
      max|*)
        # Switch to BATTERY SAVER (no effects, minimal FPS, low-power profile)
        ${hyprlandPkg}/bin/hyprctl eval ${pkgs.lib.escapeShellArg batteryHyprConfig}
        /run/wrappers/bin/sudo -n /run/current-system/sw/bin/game-platform-profile low-power 2>/dev/null || true
        echo "battery" > "$STATE_FILE"
        ${pkgs.libnotify}/bin/notify-send -t 2000 "🔋 Battery Saver" "Effects OFF + low-power profile" -i "battery-caution"
        ;;
    esac
  '';

  # Auto-apply performance mode on battery at startup
  perf-mode-auto = pkgs.writeShellScriptBin "perf-mode-auto" ''
    STATE_FILE="$HOME/.config/perf-mode-state"

    # Check if on battery
    if [ -f /sys/class/power_supply/BAT0/status ]; then
      BAT_STATUS=$(cat /sys/class/power_supply/BAT0/status)

      if [ "$BAT_STATUS" = "Discharging" ]; then
        # On battery - enable battery saver mode.
        # Right after session start Hyprland can silently drop the eval
        # during init; verify via getoption and retry, bounded.
        for _ in 1 2 3 4 5; do
          ${hyprlandPkg}/bin/hyprctl eval ${pkgs.lib.escapeShellArg batteryHyprConfig}
          ${hyprlandPkg}/bin/hyprctl getoption animations:enabled | ${pkgs.gnugrep}/bin/grep -q 'bool: false' && break
          sleep 1
        done
        echo "battery" > "$STATE_FILE"
      else
        # On AC - restore saved state or default to balanced
        SAVED_STATE=$(cat "$STATE_FILE" 2>/dev/null || echo "balanced")
        case "$SAVED_STATE" in
          battery)
            for _ in 1 2 3 4 5; do
              ${hyprlandPkg}/bin/hyprctl eval ${pkgs.lib.escapeShellArg batteryHyprConfig}
              ${hyprlandPkg}/bin/hyprctl getoption animations:enabled | ${pkgs.gnugrep}/bin/grep -q 'bool: false' && break
              sleep 1
            done
            ;;
          max)
            ${hyprlandPkg}/bin/hyprctl eval ${pkgs.lib.escapeShellArg maxHyprConfig}
            /run/wrappers/bin/sudo -n /run/current-system/sw/bin/game-platform-profile performance 2>/dev/null || true
            ;;
          *)
            ${hyprlandPkg}/bin/hyprctl eval ${pkgs.lib.escapeShellArg balancedHyprConfig}
            ;;
        esac
      fi
    fi
  '';

  # Battery-aware performance daemon (monitors power state changes via upower events)
  perf-mode-daemon = pkgs.writeShellScriptBin "perf-mode-daemon" ''
    # Monitors power state via upower events (instant reaction, zero idle CPU)

    STATE_FILE="$HOME/.config/perf-mode-state"
    PREV_FILE="$HOME/.config/perf-mode-prev-state"
    LAST_STATUS=""

    apply_mode() {
      local status="$1"
      if [ "$status" = "Discharging" ] && [ "$LAST_STATUS" != "Discharging" ]; then
        # Remember the mode we were in so AC restores it (don't clobber a manual "max")
        CURRENT=$(cat "$STATE_FILE" 2>/dev/null || echo "balanced")
        [ "$CURRENT" != "battery" ] && echo "$CURRENT" > "$PREV_FILE"
        # The initial apply at session start races Hyprland's init and can
        # be silently dropped; verify via getoption and retry, bounded.
        for _ in 1 2 3 4 5; do
          ${hyprlandPkg}/bin/hyprctl eval ${pkgs.lib.escapeShellArg batteryHyprConfig}
          ${hyprlandPkg}/bin/hyprctl getoption animations:enabled | ${pkgs.gnugrep}/bin/grep -q 'bool: false' && break
          sleep 1
        done
        echo "battery" > "$STATE_FILE"
        ${pkgs.libnotify}/bin/notify-send -t 2000 "Battery Mode" "󰂃 Battery saver auto-enabled" -i "battery-good"
        LAST_STATUS="$status"
      elif [ "$status" != "Discharging" ] && [ "$LAST_STATUS" = "Discharging" ]; then
        RESTORE=$(cat "$PREV_FILE" 2>/dev/null || echo "balanced")
        if [ "$RESTORE" = "max" ]; then
          ${hyprlandPkg}/bin/hyprctl eval ${pkgs.lib.escapeShellArg maxHyprConfig}
          /run/wrappers/bin/sudo -n /run/current-system/sw/bin/game-platform-profile performance 2>/dev/null || true
          echo "max" > "$STATE_FILE"
          ${pkgs.libnotify}/bin/notify-send -t 2000 "AC Power" "󰂄 Max performance restored" -i "battery-full-charging"
        else
          ${hyprlandPkg}/bin/hyprctl eval ${pkgs.lib.escapeShellArg balancedHyprConfig}
          echo "balanced" > "$STATE_FILE"
          ${pkgs.libnotify}/bin/notify-send -t 2000 "AC Power" "󰂄 Balanced mode restored" -i "battery-full-charging"
        fi
        LAST_STATUS="$status"
      elif [ -z "$LAST_STATUS" ]; then
        LAST_STATUS="$status"
      fi
    }

    # Apply initial state
    if [ -f /sys/class/power_supply/BAT0/status ]; then
      apply_mode "$(cat /sys/class/power_supply/BAT0/status)"
    fi

    # Listen for upower events (blocks until event, zero CPU when idle)
    ${pkgs.upower}/bin/upower --monitor-detail | while read -r line; do
      if echo "$line" | ${pkgs.gnugrep}/bin/grep -q "state:"; then
        state=$(echo "$line" | ${pkgs.gnused}/bin/sed 's/.*state:\s*//' | ${pkgs.findutils}/bin/xargs)
        case "$state" in
          discharging) apply_mode "Discharging" ;;
          # pending-charge = AC with charge thresholds holding the battery
          # (BAT0 "Not charging"); with conservation mode this is the only
          # state a plug-in above the stop threshold ever produces.
          charging|fully-charged|pending-charge) apply_mode "Charging" ;;
        esac
      fi
    done
  '';

  # Quick notes - Open floating terminal with nvim for quick note-taking
  quick-notes = pkgs.writeShellScriptBin "quick-notes" ''
        set -euo pipefail

        # Notes directory (create if doesn't exist)
        NOTES_DIR="$HOME/Notes"
        mkdir -p "$NOTES_DIR"

        # Generate filename with timestamp
        DATE=$(date +%Y-%m-%d)
        TIME=$(date +%H-%M-%S)
        NOTE_FILE="$NOTES_DIR/quick-$DATE-$TIME.md"

        # Create note template
        cat > "$NOTE_FILE" << EOF
    # Quick Note - $(date '+%Y-%m-%d %H:%M')

    ---

    EOF

        # Open in floating Ghostty with nvim
        # The window rule in Hyprland will make it float
        ghostty --class="quick-notes" -e nvim "+normal G" "$NOTE_FILE"
  '';

  # Hyprland keybindings cheatsheet - shows all shortcuts in a notification
  hypr-keys = pkgs.writeShellScriptBin "hypr-keys" ''
        # Get current states
        PERF_STATE=$(cat "$HOME/.config/perf-mode-state" 2>/dev/null || echo "balanced")
        # Read the real threshold: TLP reapplies 55/60 at boot, so the
        # battery-mode state file is stale until the next toggle.
        case "$(cat /sys/class/power_supply/BAT0/charge_control_end_threshold 2>/dev/null)" in
          60|"") BAT_MODE="conservation" ;;
          *)     BAT_MODE="full" ;;
        esac
        BLUELIGHT=$(cat "$HOME/.config/bluelight-state" 2>/dev/null || echo "off")

        case "$PERF_STATE" in
          battery) PERF_ICON="󰂃" ;;
          max)     PERF_ICON="🚀" ;;
          *)       PERF_ICON="󰂄" ;;
        esac

        case "$BAT_MODE" in
          conservation) BAT_ICON="󰂃 55-60%" ;;
          full) BAT_ICON="󰁹 95-100%" ;;
          *) BAT_ICON="?" ;;
        esac

        if [ "$BLUELIGHT" = "off" ]; then
          BL_ICON="󰖙 Off"
        else
          BL_ICON="󰖨 $BLUELIGHT K"
        fi

        INFO="${keymap.pango}"

        ${pkgs.libnotify}/bin/notify-send -t 20000 "⌨ Hyprland Shortcuts" "$INFO" -i "input-keyboard"
  '';

  # System info panel - Shows system stats in a notification or floating window
  sysinfo-panel = pkgs.writeShellScriptBin "sysinfo-panel" ''
        set -euo pipefail

        # Colors for output
        BOLD='\033[1m'
        DIM='\033[2m'
        RESET='\033[0m'
        YELLOW='\033[33m'
        CYAN='\033[36m'
        GREEN='\033[32m'
        RED='\033[31m'

        # Gather system info
        HOSTNAME=$(hostname)
        KERNEL=$(uname -r)
        UPTIME=$(uptime -p | sed 's/up //')

        # CPU info
        CPU_MODEL=$(${pkgs.gawk}/bin/awk -F': ' '/model name/{print $2; exit}' /proc/cpuinfo)
        CPU_USAGE=$(${pkgs.procps}/bin/ps -A -o pcpu | ${pkgs.gawk}/bin/awk '{s+=$1} END {printf "%.1f", s}')
        CPU_TEMP=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null | ${pkgs.gawk}/bin/awk '{printf "%.1f", $1/1000}')

        # Memory info
        MEM_INFO=$(free -h | ${pkgs.gawk}/bin/awk '/^Mem:/{print $3 "/" $2}')
        MEM_PERCENT=$(free | ${pkgs.gawk}/bin/awk '/^Mem:/{printf "%.0f", $3/$2*100}')

        # Disk info
        DISK_INFO=$(df -h / | ${pkgs.gawk}/bin/awk 'NR==2{print $3 "/" $2 " (" $5 ")"}')

        # Battery info
        if [ -f /sys/class/power_supply/BAT0/capacity ]; then
          BAT_CAP=$(cat /sys/class/power_supply/BAT0/capacity)
          BAT_STATUS=$(cat /sys/class/power_supply/BAT0/status)
          # Get charge thresholds if available
          if [ -f /sys/class/power_supply/BAT0/charge_control_start_threshold ]; then
            BAT_START=$(cat /sys/class/power_supply/BAT0/charge_control_start_threshold)
            BAT_END=$(cat /sys/class/power_supply/BAT0/charge_control_end_threshold)
            BAT_THRESHOLDS="[$BAT_START-$BAT_END%]"
          else
            BAT_THRESHOLDS=""
          fi
          BATTERY="$BAT_CAP% ($BAT_STATUS) $BAT_THRESHOLDS"
        else
          BATTERY="N/A"
        fi

        # Network info
        NET_IFACE=$(${pkgs.iproute2}/bin/ip route | ${pkgs.gawk}/bin/awk '/default/{print $5; exit}')
        if [ -n "$NET_IFACE" ]; then
          NET_IP=$(${pkgs.iproute2}/bin/ip -4 addr show "$NET_IFACE" | ${pkgs.gawk}/bin/awk '/inet /{print $2}' | cut -d'/' -f1)
          # Check for VPN
          if ${pkgs.iproute2}/bin/ip link show | ${pkgs.gnugrep}/bin/grep -q "proton"; then
            VPN_STATUS="🔒 VPN"
          else
            VPN_STATUS="No VPN"
          fi
        else
          NET_IP="Disconnected"
          VPN_STATUS="No VPN"
        fi

        # GPU info (AMD) — resolve the amdgpu card dynamically; the DRM card index
        # is not stable across boots, and only the GPU exposes gpu_busy_percent.
        GPU_BUSY=$(cat /sys/class/drm/card*/device/gpu_busy_percent 2>/dev/null | head -1)
        if [ -n "$GPU_BUSY" ]; then
          GPU_USAGE="$GPU_BUSY%"
        else
          GPU_USAGE="N/A"
        fi

        # Services status
        LLAMA_STATUS=$(systemctl is-active llama-cpp 2>/dev/null || echo "inactive")
        PODMAN_STATUS=$(systemctl is-active podman 2>/dev/null || echo "inactive")

        # Blue light filter status
        BLUELIGHT_STATE=$(cat "$HOME/.config/bluelight-state" 2>/dev/null || echo "off")
        if [ "$BLUELIGHT_STATE" = "off" ]; then
          BLUELIGHT="Off"
        else
          BLUELIGHT="$BLUELIGHT_STATE K"
        fi

        # Format output for notification
        INFO="<b>󰌢 $HOSTNAME</b>
    <small>$DIM Kernel: $KERNEL</small>
    <small>$DIM Uptime: $UPTIME</small>

    <b>󰻠 CPU</b>  $CPU_USAGE% @ $CPU_TEMP°C
    <b>󰍛 RAM</b>  $MEM_INFO ($MEM_PERCENT%)
    <b>󰋊 Disk</b>  $DISK_INFO
    <b>󰂄 Battery</b>  $BATTERY
    <b>󰢮 GPU</b>  $GPU_USAGE

    <b>󰖩 Network</b>  $NET_IP
    <b>󰦝 VPN</b>  $VPN_STATUS
    <b>󰖨 Filter</b>  $BLUELIGHT

    <b>Services</b>
      llama.cpp: $LLAMA_STATUS
      Podman: $PODMAN_STATUS"

        # Show notification with longer timeout
        ${pkgs.libnotify}/bin/notify-send -t 10000 "System Info" "$INFO" -i "utilities-system-monitor"
  '';

  # WiFi management script - toggle, reconnect, or connect to new network
  wifi-manage = pkgs.writeShellScriptBin "wifi-manage" ''
    set -euo pipefail

    ACTION="''${1:-toggle}"

    case "$ACTION" in
      toggle)
        # Toggle WiFi on/off
        STATUS=$(nmcli radio wifi)
        if [ "$STATUS" = "enabled" ]; then
          nmcli radio wifi off
          ${pkgs.libnotify}/bin/notify-send -t 2000 "WiFi" "󰤭  WiFi disabled" -i "network-wireless-offline"
        else
          nmcli radio wifi on
          ${pkgs.libnotify}/bin/notify-send -t 2000 "WiFi" "󰤨  WiFi enabled" -i "network-wireless"
        fi
        ;;
      reconnect)
        # Force reconnect: reload ath11k driver + restart NetworkManager
        ${pkgs.libnotify}/bin/notify-send -t 2000 "WiFi" "󰤩  Reconnecting..." -i "network-wireless-acquiring"
        # Restart the WiFi interface
        nmcli radio wifi off
        sleep 1
        nmcli radio wifi on
        sleep 3
        # Check if connected
        if nmcli -t -f STATE general | grep -q "connected"; then
          SSID=$(nmcli -t -f ACTIVE,SSID dev wifi | grep "^yes" | cut -d: -f2)
          ${pkgs.libnotify}/bin/notify-send -t 3000 "WiFi" "󰤨  Connected to $SSID" -i "network-wireless"
        else
          ${pkgs.libnotify}/bin/notify-send -t 3000 "WiFi" "󰤭  Not connected. Try SUPER+SHIFT+F2 to pick a network" -i "network-wireless-offline"
        fi
        ;;
      scan)
        # Scan and connect via wofi menu
        ${pkgs.libnotify}/bin/notify-send -t 1500 "WiFi" "󰤩  Scanning..." -i "network-wireless-acquiring"
        nmcli radio wifi on 2>/dev/null || true
        sleep 1
        # Get available networks (deduplicated, sorted by signal)
        NETWORKS=$(nmcli -t -f SIGNAL,SECURITY,SSID dev wifi list --rescan yes 2>/dev/null | \
          ${pkgs.gawk}/bin/awk -F: 'NF>=3 && $3!="" {
            sig=$1; sec=$2; ssid=$3;
            icon = (sig+0 >= 75) ? "󰤨" : (sig+0 >= 50) ? "󰤥" : (sig+0 >= 25) ? "󰤢" : "󰤟";
            lock = (sec != "" && sec != "--") ? "󰌾" : "󰌿";
            if (!seen[ssid]++) printf "%s %s %s (%s%%)\n", icon, lock, ssid, sig
          }')

        if [ -z "$NETWORKS" ]; then
          ${pkgs.libnotify}/bin/notify-send -t 3000 "WiFi" "No networks found" -i "network-wireless-offline"
          exit 1
        fi

        # Show in wofi
        CHOSEN=$(echo "$NETWORKS" | ${pkgs.wofi}/bin/wofi --dmenu --prompt "WiFi Network" --width 400 --height 300) || exit 0

        # Extract SSID (remove icon, lock, and signal from the line)
        SSID=$(echo "$CHOSEN" | ${pkgs.gnused}/bin/sed 's/^[^ ]* [^ ]* //' | ${pkgs.gnused}/bin/sed 's/ ([0-9]*%)$//')

        # Check if already a saved connection
        if nmcli -t -f NAME connection show | grep -qx "$SSID"; then
          nmcli connection up "$SSID" && \
            ${pkgs.libnotify}/bin/notify-send -t 3000 "WiFi" "󰤨  Connected to $SSID" -i "network-wireless" || \
            ${pkgs.libnotify}/bin/notify-send -t 3000 "WiFi" "󰤭  Failed to connect to $SSID" -i "network-wireless-offline"
        else
          # New network - check if it needs a password
          SECURITY=$(nmcli -t -f SSID,SECURITY dev wifi list | grep "^$SSID:" | head -1 | cut -d: -f2)
          if [ -n "$SECURITY" ] && [ "$SECURITY" != "--" ]; then
            # Ask for password via wofi
            PASSWORD=$(echo "" | ${pkgs.wofi}/bin/wofi --dmenu --prompt "Password for $SSID" --password --width 400 --height 100) || exit 0
            nmcli device wifi connect "$SSID" password "$PASSWORD" && \
              ${pkgs.libnotify}/bin/notify-send -t 3000 "WiFi" "󰤨  Connected to $SSID" -i "network-wireless" || \
              ${pkgs.libnotify}/bin/notify-send -t 3000 "WiFi" "󰤭  Failed (wrong password?)" -i "network-wireless-offline"
          else
            nmcli device wifi connect "$SSID" && \
              ${pkgs.libnotify}/bin/notify-send -t 3000 "WiFi" "󰤨  Connected to $SSID (open)" -i "network-wireless" || \
              ${pkgs.libnotify}/bin/notify-send -t 3000 "WiFi" "󰤭  Failed to connect" -i "network-wireless-offline"
          fi
        fi
        ;;
    esac
  '';

  # Smart PiP opacity daemons (transparent when overlapped, opaque elsewhere).
  youtube-opacity-daemon = mkOpacityDaemon {
    name = "youtube-opacity-daemon";
    class = "brave-youtube.com__-Default";
    stateFile = "/tmp/youtube-pip-state";
  };

  twitch-opacity-daemon = mkOpacityDaemon {
    name = "twitch-opacity-daemon";
    class = "brave-twitch.tv__-Default";
    stateFile = "/tmp/twitch-pip-state";
  };

  battery-mode = pkgs.writeShellScriptBin "battery-mode" ''
    # Battery charge mode toggle for ThinkPad (requires sudo privileges)
    # Conservation (55-60%, default on AC) <-> Full (95-100%, before travel).
    # TLP reapplies 55/60 at every boot, so Full is a one-trip override.

    STATE_FILE="$HOME/.config/battery-mode-state"

    # Derive current mode from the real threshold: TLP reapplies its
    # configured 55/60 at every boot, so the state file goes stale across
    # reboots. Resync it here; hypr-keys reads it for display.
    THRESHOLD_FILE="/sys/class/power_supply/BAT0/charge_control_end_threshold"
    if [ -r "$THRESHOLD_FILE" ]; then
      case "$(cat "$THRESHOLD_FILE")" in
        60) CURRENT_MODE="conservation" ;;
        *)  CURRENT_MODE="full" ;;
      esac
      echo "$CURRENT_MODE" > "$STATE_FILE"
    elif [ -f "$STATE_FILE" ]; then
      CURRENT_MODE=$(cat "$STATE_FILE")
    else
      CURRENT_MODE="conservation"
    fi

    # Determine next mode
    case "$CURRENT_MODE" in
      conservation)
        NEXT_MODE="full"
        START=95
        STOP=100
        ICON="battery-full-charging"
        TITLE="Full Mode"
        DESC="Charge: 95-100% (before travel)"
        ;;
      *)
        NEXT_MODE="conservation"
        START=55
        STOP=60
        ICON="battery-low-charging"
        TITLE="Conservation Mode"
        DESC="Charge: 55-60% (always on AC)"
        ;;
    esac

    # Apply settings using official TLP command
    if command -v tlp &> /dev/null; then
      sudo tlp setcharge $START $STOP BAT0

      if [ $? -eq 0 ]; then
        echo "$NEXT_MODE" > "$STATE_FILE"
        ${pkgs.libnotify}/bin/notify-send -t 3000 "$TITLE" "$DESC" -i "$ICON"
      else
        ${pkgs.libnotify}/bin/notify-send -t 3000 "Battery Error" "Failed to change mode" -i "dialog-error"
      fi
    else
      ${pkgs.libnotify}/bin/notify-send -t 3000 "Error" "TLP is not installed" -i "dialog-error"
    fi
  '';

  touchpad-toggle = pkgs.writeShellScriptBin "touchpad-toggle" ''
    set -euo pipefail

    DEVICE=$(${hyprlandPkg}/bin/hyprctl devices -j | ${pkgs.jq}/bin/jq -r '
      .mice
      | map(select((.name // "" | ascii_downcase | test("touchpad"))))
      | .[0].name // empty
    ')

    if [ -z "$DEVICE" ]; then
      ${pkgs.libnotify}/bin/notify-send -t 2000 "Touchpad" "No touchpad detected" -i "dialog-error"
      exit 1
    fi

    # The name is pasted into Lua below and comes from the device itself:
    # refuse anything that could close the string (quote, backslash, newline).
    case "$DEVICE" in
      *[!a-zA-Z0-9\ ._:/-]*)
        ${pkgs.libnotify}/bin/notify-send -t 3000 "Touchpad" "Unexpected device name, not toggled" -i "dialog-error"
        exit 1
        ;;
    esac

    STATE_FILE="''${XDG_RUNTIME_DIR:-/tmp}/touchpad-state"
    CURRENT=$(cat "$STATE_FILE" 2>/dev/null || echo "enabled")

    # Hyprland 0.55 Lua parser rejects `hyprctl keyword` ("Use eval"); the
    # runtime equivalent for per-device config is hl.device() via `eval`.
    if [ "$CURRENT" = "enabled" ]; then
      ${hyprlandPkg}/bin/hyprctl eval "hl.device({ name = \"$DEVICE\", enabled = false })"
      echo "disabled" > "$STATE_FILE"
      ${pkgs.libnotify}/bin/notify-send -t 2000 "Touchpad" "Disabled" -i "input-touchpad"
    else
      ${hyprlandPkg}/bin/hyprctl eval "hl.device({ name = \"$DEVICE\", enabled = true })"
      echo "enabled" > "$STATE_FILE"
      ${pkgs.libnotify}/bin/notify-send -t 2000 "Touchpad" "Enabled" -i "input-touchpad"
    fi
  '';

  # Toggle the laptop's internal screen (eDP-1) on/off. Disabling it pushes
  # everything onto the external; refuses to disable the only active monitor.
  monitor-toggle = pkgs.writeShellScriptBin "monitor-toggle" ''
    set -euo pipefail

    MON="eDP-1"
    JQ="${pkgs.jq}/bin/jq"

    # Names of currently active (enabled) monitors.
    ACTIVE=$(${hyprlandPkg}/bin/hyprctl monitors -j | "$JQ" -r '.[].name')
    COUNT=$(printf '%s\n' "$ACTIVE" | ${pkgs.gnugrep}/bin/grep -c .)

    if printf '%s\n' "$ACTIVE" | ${pkgs.gnugrep}/bin/grep -qx "$MON"; then
      # eDP-1 is on. Keep it on if it is the only screen left.
      if [ "$COUNT" -le 1 ]; then
        ${pkgs.libnotify}/bin/notify-send -t 2000 "Laptop screen" "Only active screen, kept on" -i "video-display"
        exit 0
      fi
      ${hyprlandPkg}/bin/hyprctl eval "hl.monitor({ output = \"$MON\", disabled = true })"
      ${pkgs.libnotify}/bin/notify-send -t 2000 "Laptop screen" "Off (everything on the external)" -i "video-display"
    else
      # eDP-1 is off, restore its normal config (matches monitors.lua).
      ${hyprlandPkg}/bin/hyprctl eval "hl.monitor({ output = \"$MON\", disabled = false, mode = \"1920x1200@60\", position = \"0x1080\", scale = 1 })"
      ${pkgs.libnotify}/bin/notify-send -t 2000 "Laptop screen" "On" -i "video-display"
    fi
  '';

  hypr-current-workspace-launch = pkgs.writeShellScriptBin "hypr-current-workspace-launch" ''
    set -euo pipefail

    if [ "$#" -lt 2 ]; then
      echo "usage: hypr-current-workspace-launch <class-regex> <command> [args...]" >&2
      exit 64
    fi

    CLASS_RE="$1"
    shift

    # Preserve URI/file actions from .desktop handlers. Plain app launches get
    # smart focusing; protocol launches should still be delivered to the app.
    if [ "$#" -gt 1 ]; then
      exec "$@"
    fi

    JQ="${pkgs.jq}/bin/jq"

    if ! CLIENTS_JSON=$(hyprctl clients -j 2>/dev/null); then
      exec "$@"
    fi

    WIN=$(printf '%s\n' "$CLIENTS_JSON" | "$JQ" -r --arg class_re "$CLASS_RE" '
      [
        .[]
        | select(
            ((.class // "") | test($class_re))
            or ((.initialClass // "") | test($class_re))
          )
        | select((.mapped // true) == true)
      ]
      | sort_by(if ((.focusHistoryID // 999999) < 0) then 999999 else (.focusHistoryID // 999999) end)
      | .[0].address // empty
    ')

    if [ -z "$WIN" ]; then
      exec "$@"
    fi

    ACTIVE_WS=$(hyprctl activeworkspace -j 2>/dev/null | "$JQ" -r '.id // empty' || true)
    case "$ACTIVE_WS" in
      ""|null|-*) ;;
      *) hyprctl eval "hl.dispatch(hl.dsp.window.move({ workspace = $ACTIVE_WS, follow = false, window = 'address:$WIN' }))" >/dev/null 2>&1 || true ;;
    esac

    hyprctl eval "hl.dispatch(hl.dsp.focus({ window = 'address:$WIN' }))" >/dev/null 2>&1 || true
  '';

  # Single-word command so hypr-current-workspace-launch keeps its focus logic
  # (it execs directly when given more than one argument). The scope puts
  # Ferdium under app-ferdium.slice (memory caps in system/performance.nix).
  ferdium-scoped = pkgs.writeShellScriptBin "ferdium-scoped" ''
    exec ${pkgs.systemd}/bin/systemd-run --user --quiet --scope --slice=app-ferdium.slice ferdium "$@"
  '';

  ferdium-current-workspace = pkgs.writeShellScriptBin "ferdium-current-workspace" ''
    exec ${hypr-current-workspace-launch}/bin/hypr-current-workspace-launch '^(ferdium|Ferdium)$' ${ferdium-scoped}/bin/ferdium-scoped "$@"
  '';

  vesktop-current-workspace = pkgs.writeShellScriptBin "vesktop-current-workspace" ''
    exec ${hypr-current-workspace-launch}/bin/hypr-current-workspace-launch '^(vesktop|Vesktop)$' vesktop "$@"
  '';

  spotify-current-workspace = pkgs.writeShellScriptBin "spotify-current-workspace" ''
    exec ${hypr-current-workspace-launch}/bin/hypr-current-workspace-launch '^(spotify|Spotify)$' spotify "$@"
  '';

  telegram-current-workspace = pkgs.writeShellScriptBin "telegram-current-workspace" ''
    exec ${hypr-current-workspace-launch}/bin/hypr-current-workspace-launch '^(telegram-desktop|org\.telegram\.desktop|TelegramDesktop|Telegram)$' Telegram "$@"
  '';

  keepassxc-current-workspace = pkgs.writeShellScriptBin "keepassxc-current-workspace" ''
    exec ${hypr-current-workspace-launch}/bin/hypr-current-workspace-launch '^(org\.keepassxc\.KeePassXC|keepassxc|KeePassXC)$' keepassxc "$@"
  '';

  joplin-current-workspace = pkgs.writeShellScriptBin "joplin-current-workspace" ''
    exec ${hypr-current-workspace-launch}/bin/hypr-current-workspace-launch '^(@joplin/app-desktop|joplin|Joplin|joplin-desktop)$' joplin-desktop "$@"
  '';

  bruno-current-workspace = pkgs.writeShellScriptBin "bruno-current-workspace" ''
    exec ${hypr-current-workspace-launch}/bin/hypr-current-workspace-launch '^(bruno|Bruno)$' bruno "$@"
  '';

  rustdesk-current-workspace = pkgs.writeShellScriptBin "rustdesk-current-workspace" ''
    exec ${hypr-current-workspace-launch}/bin/hypr-current-workspace-launch '^(rustdesk|RustDesk)$' rustdesk "$@"
  '';

  # Voice: every transcribed utterance lands here. Gemini Flash-Lite decides
  # whether it is an instruction (mapped to actions from the fixed allowlist
  # below and executed here) or text to write (typed into the focused
  # window). Every action is a case entry; the model can only pick from that
  # list, so a misheard sentence cannot run anything else. Shutdown, reboot,
  # suspend and file operations are deliberately not offered.
  # Every request and the raw plan Gemini returned are appended to
  # ~/.local/state/voice-terminal/<date>.log (kept 7 days, see default.nix).
  voice-command = pkgs.writeShellScriptBin "voice-command" ''
    NOTIFY="${pkgs.libnotify}/bin/notify-send"
    CURL="${pkgs.curl}/bin/curl"
    JQ="${pkgs.jq}/bin/jq"
    WTYPE="${pkgs.wtype}/bin/wtype"
    HYPRCTL="${hyprlandPkg}/bin/hyprctl"
    KEY_FILE="$HOME/.config/sops-nix/secrets/gemini_api_key"
    API="https://generativelanguage.googleapis.com/v1beta/interactions"
    ICON="audio-input-microphone"

    REQUEST="$*"
    [ -n "$REQUEST" ] || exit 0
    LOG_DIR="$HOME/.local/state/voice-terminal"
    mkdir -p "$LOG_DIR"
    LOG="$LOG_DIR/$(${pkgs.coreutils}/bin/date +%F).log"
    log() { printf '%s command: %s\n' "$(${pkgs.coreutils}/bin/date '+%H:%M:%S')" "$*" >> "$LOG"; }
    log "request: $REQUEST"
    T0=$(${pkgs.coreutils}/bin/date +%s%N)

    read -r -d "" ACTIONS <<'EOF'
    launch_brave: go to the Brave web browser (opens it if needed)
    launch_vscode: go to VS Code, the code editor (opens it if needed)
    launch_terminal: go to the terminal, Ghostty (opens one if none is open)
    launch_terminal_new: open a new terminal window even if one is open
    terminal_in_project (arg: project or folder name as spoken): open a terminal directly inside that project folder
    terminal_run (arg: the command, e.g. "ls", "git status", "df -h"): run a harmless read-only shell command in the terminal; only ls, ll, la, tree, pwd, cat, head, tail, git status/log/diff/branch, df, free, uptime, date, btop, htop, keys are allowed
    launch_files: go to the file manager Nemo (opens it if needed)
    launch_audio_panel: go to the audio/sound control panel (opens it if needed)
    launch_notes: open a quick note
    launch_ferdium: go to Ferdium, the messaging app that hosts WhatsApp, Messenger, Slack, Discord web and similar chats (opens it if needed)
    ferdium_service (arg: number 1-9): after launch_ferdium, select the Nth chat service tab ($FERDIUM_SERVICES)
    whatsapp_chat (arg: contact or group name as spoken): after launch_ferdium (and ferdium_service when a number was given), open the conversation with that person; use it for "go to the conversation with X", "reply to X", "write to X" in any language
    (to write a message in the open chat, add type_text with the dictated text afterwards: it is written, not sent)
    launch_spotify | launch_telegram | launch_discord | launch_keepassxc | launch_joplin: go to that app (opens it if needed)
    open_url (arg: full https URL): open a website in the browser
    web_search (arg: the search query): search the web
    type_text (arg: the text): write the given text where the cursor is, in whatever app is focused (browser, editor, chat, terminal). Any "write ...", "escreve ...", "tell them ...", "reply ..." in any language followed by words means type_text with exactly those words; if the user says "write" with nothing after it, ask what to write instead
    window_close, window_fullscreen, window_float: act on the focused window
    workspace (arg: number 1-10; also called space, desktop, screen, ecra, area de trabalho, in any language): switch to that workspace
    move_to_workspace (arg: number 1-10): move the focused window to that workspace
    scratchpad_toggle: show or hide the scratchpad (special workspace)
    media_play_pause, media_next, media_previous, media_stop
    volume_up, volume_down, volume_mute, mic_mute, brightness_up, brightness_down
    screenshot_area, screenshot_full, lock_screen, clipboard_history, keyboard_layout_next
    bluelight_toggle, bluelight_off, battery_mode_toggle, performance_mode_cycle, touchpad_toggle, wifi_reconnect
    theme_day, theme_night, youtube_pip, twitch_pip
    EOF
    FERDIUM_SERVICES="${voiceFerdiumServices}"
    ACTIONS="''${ACTIONS//\$FERDIUM_SERVICES/$FERDIUM_SERVICES}"
    SYSTEM="You receive what the user just said to a Linux laptop (French, Portuguese or English) and decide what to do.
    If it is an instruction to the computer (open, go to, close, search, type, run, switch, lock, play, volume, brightness...), return the actions from the list below, in execution order, several if needed, and an empty dictation.
    If it is not an instruction to the computer, it is text the user wants written where the cursor is (a message, a note, a greeting, a question to someone, any sentence): return no actions and put the exact text, cleaned of fillers, in dictation. You are not a chatbot: never answer or converse, never put a reply of your own in dictation.
    If it is an instruction that matches nothing in the list, or asks to shut down, reboot, delete or destroy anything, return no actions and an empty dictation, and explain briefly in reply.
    Reply in the language of the request, max 8 words. Actions:
    $ACTIONS"
    SCHEMA='{"type":"object","properties":{"actions":{"type":"array","items":{"type":"object","properties":{"action":{"type":"string"},"arg":{"type":"string"}},"required":["action"]}},"dictation":{"type":"string"},"reply":{"type":"string"}},"required":["actions","dictation","reply"]}'

    RESP=$(mktemp)
    # The key reaches curl as a header file (process substitution), not as an
    # argument: /proc/<pid>/cmdline is readable by every local process.
    $JQ -n --arg sys "$SYSTEM" --arg u "$REQUEST" --argjson schema "$SCHEMA" \
      '{model: "gemini-3.5-flash-lite", system_instruction: $sys, input: $u,
        generation_config: {temperature: 0, thinking_level: "minimal"},
        response_format: {type: "text", mime_type: "application/json", schema: $schema}}' \
      | $CURL -sS -m 30 -o "$RESP" -w '%{http_code}' -X POST "$API" \
          -H @<(printf 'x-goog-api-key: %s\n' "$(cat "$KEY_FILE" 2>/dev/null)") \
          -H "Content-Type: application/json" --data-binary @- > "$RESP.code"
    HTTP=$(cat "$RESP.code"); rm -f "$RESP.code"
    log "gemini http=$HTTP in $(( ($(${pkgs.coreutils}/bin/date +%s%N) - T0) / 1000000 ))ms"
    if [ "$HTTP" != "200" ]; then
      ERR=$($JQ -r '.error.message // empty' "$RESP" 2>/dev/null | cut -c1-120)
      rm -f "$RESP"
      log "error: $ERR"
      $NOTIFY -u critical -t 5000 "Voice command" "Request failed (HTTP ''${HTTP:-0}) ''${ERR:+: $ERR}" -i "$ICON"
      exit 1
    fi
    PLAN=$($JQ -r '[.steps[] | select(.type == "model_output") | .content[] | select(.type == "text") | .text] | join("")' "$RESP" 2>/dev/null)
    rm -f "$RESP"
    log "plan: $(printf '%s' "$PLAN" | $JQ -c . 2>/dev/null || printf '%s' "$PLAN" | head -c 300)"
    if ! printf '%s' "$PLAN" | $JQ -e '.actions' >/dev/null 2>&1; then
      $NOTIFY -t 4000 "Voice command" "Could not understand: $REQUEST" -i "$ICON"
      exit 1
    fi
    REPLY=$(printf '%s' "$PLAN" | $JQ -r '.reply // empty')
    DICTATION=$(printf '%s' "$PLAN" | $JQ -r '.dictation // empty')
    COUNT=$(printf '%s' "$PLAN" | $JQ -r '.actions | length')

    hypr() { $HYPRCTL eval "hl.dispatch($1)" >/dev/null 2>&1; }
    is_ws() { case "$1" in [1-9]|10) return 0 ;; *) return 1 ;; esac; }
    # project_dir <name>: newest folder matching the spoken name under the
    # fixed roots below (case-insensitive, spaces/dashes/underscores ignored).
    # The model only supplies a name; nothing it returns is run as a command.
    project_dir() {
      local want
      want=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -d ' _-')
      for root in "$HOME/codes" "$HOME/dotfiles" "$HOME/Documents"; do
        [ -d "$root" ] || continue
        ${pkgs.findutils}/bin/find "$root" -mindepth 1 -maxdepth 2 -type d -not -path '*/.*' -not -path '*/node_modules*' -printf '%T@ %p\n' 2>/dev/null
      done | sort -rn | ${pkgs.gawk}/bin/awk -v want="$want" '
        { dir = $2; name = tolower(dir); sub(/.*\//, "", name); gsub(/[ _-]/, "", name)
          if (name == want) { print dir; found = 1; exit }
          if (prefix == "" && index(name, want) == 1) prefix = dir }
        END { if (!found && prefix != "") print prefix }'
    }

    # type_into_focus <text>: terminals take wtype keystrokes fine, but
    # Chromium apps (Ferdium, Brave, VS Code) drop most of them (a short
    # dictated sentence came out as "s"), so paste through the clipboard there
    # and restore the previous clipboard afterwards.
    type_into_focus() {
      local text="$1" cls prev
      cls=$($HYPRCTL activewindow -j 2>/dev/null | $JQ -r '.class // ""')
      case "$cls" in
        com.mitchellh.ghostty|ghostty|Alacritty|kitty|foot)
          # wtype presses Enter, Tab or Escape for a line break (LF or CR),
          # tab or escape character: in a terminal that would submit the
          # line without "send". Control characters become spaces.
          printf '%s' "$text" | LC_ALL=C tr '\000-\037\177' ' ' | $WTYPE - ;;
        *)
          # --sensitive keeps the dictated text, and a restored password
          # manager entry, out of the cliphist history.
          prev=$(${pkgs.wl-clipboard}/bin/wl-paste -n 2>/dev/null || true)
          printf '%s' "$text" | ${pkgs.wl-clipboard}/bin/wl-copy --sensitive
          sleep 0.15
          $WTYPE -M ctrl -k v -m ctrl
          sleep 0.4
          if [ -n "$prev" ]; then printf '%s' "$prev" | ${pkgs.wl-clipboard}/bin/wl-copy --sensitive; else ${pkgs.wl-clipboard}/bin/wl-copy --clear; fi ;;
      esac
    }

    # whatsapp_chat <name>: WhatsApp Web shortcuts inside Ferdium. Ctrl+Alt+/
    # focuses the chat search, the name is pasted, Enter opens the first
    # match and leaves the cursor in the message box.
    open_whatsapp_chat() {
      $WTYPE -M ctrl -M alt -k slash -m alt -m ctrl
      sleep 0.6
      type_into_focus "$1"
      sleep 1.2
      $WTYPE -k Return
      sleep 0.6
    }

    # need_ferdium: the chat keystrokes (tab switch, search, Enter) must only
    # reach Ferdium. Waits up to 10 s for it to take focus after
    # launch_ferdium; otherwise the whole plan stops, so neither the contact
    # name nor the message is typed into another window.
    FERDIUM_RE='^(ferdium|Ferdium)$'
    need_ferdium() {
      local n=0
      while [ "$n" -lt 20 ]; do
        $HYPRCTL activewindow -j 2>/dev/null | $JQ -e --arg re "$FERDIUM_RE" '(.class // "") | test($re)' >/dev/null && return 0
        sleep 0.5
        n=$((n + 1))
      done
      log "stopped: Ferdium is not focused"
      $NOTIFY -t 4000 "Voice command" "Ferdium is not focused, nothing was typed" -i "$ICON"
      exit 1
    }

    # terminal_run: only read-only commands, no shell metacharacters, no zsh
    # history expansion (!) and no control characters (wtype presses Enter
    # for a CR, which would start a second command). The
    # command is typed into the focused terminal (focusing or opening one
    # first) and sent with Enter; nothing is executed by this script itself.
    TERMINAL_RE='^(com\.mitchellh\.ghostty|ghostty)$'
    run_in_terminal() {
      local cmd="$1" first
      case "$cmd" in *[\;\|\&\`\$\>\<\(\)\{\}\\\!]*|*[[:cntrl:]]*) log "terminal_run refused (metacharacters): $cmd"; return 1 ;; esac
      first=''${cmd%% *}
      case "$first" in
        ls|ll|la|pwd|cat|head|tail|df|free|uptime|date|btop|htop|keys) ;;
        # Classic tree writes its listing to a file with -o
        tree) if printf '%s' "$cmd" | ${pkgs.gnugrep}/bin/grep -qE ' -[^- ]*o'; then log "terminal_run refused: $cmd"; return 1; fi ;;
        # --output writes a file; git branch only in its listing forms
        git) case "$cmd" in
               *--output*) log "terminal_run refused: $cmd"; return 1 ;;
               "git status"*|"git log"*|"git diff"*|"git branch"|"git branch -a"|"git branch -r"|"git branch -v"|"git branch -vv") ;;
               *) log "terminal_run refused: $cmd"; return 1 ;;
             esac ;;
        *) log "terminal_run refused: $cmd"; return 1 ;;
      esac
      if ! $HYPRCTL activewindow -j 2>/dev/null | $JQ -e --arg re "$TERMINAL_RE" '(.class // "") | test($re)' >/dev/null; then
        go "$TERMINAL_RE" ghostty
        sleep 1.5
      fi
      log "terminal_run: $cmd"
      printf '%s' "$cmd" | $WTYPE -
      $WTYPE -k Return
    }

    # go <class-regex> <command...>: focus the most recently used window of
    # that app (Hyprland switches to its workspace), or launch it.
    go() {
      local re="$1" win
      shift
      win=$($HYPRCTL clients -j 2>/dev/null | $JQ -r --arg re "$re" '
        [ .[] | select(((.class // "") | test($re)) or ((.initialClass // "") | test($re)))
              | select((.mapped // true) == true) ]
        | sort_by(if ((.focusHistoryID // 999999) < 0) then 999999 else (.focusHistoryID // 999999) end)
        | .[0].address // empty')
      if [ -n "$win" ]; then
        log "focus: existing window $re"
        hypr "hl.dsp.focus({ window = 'address:$win' })"
      else
        log "launch: $1"
        "$@" >/dev/null 2>&1 &
      fi
    }

    if [ "$COUNT" -eq 0 ]; then
      if [ -n "$DICTATION" ]; then
        # The model only decides that this is dictation: what is typed is
        # the transcript itself, not the model's copy of it (which dropped
        # words, 2026-12-22 log). voice-terminal passes the window that had
        # focus when the recording started.
        if [ -n "''${VOICE_TARGET_ADDR:-}" ] && [ "$($HYPRCTL activewindow -j 2>/dev/null | $JQ -r '.address // ""')" != "$VOICE_TARGET_ADDR" ]; then
          printf '%s' "$REQUEST" | ${pkgs.wl-clipboard}/bin/wl-copy
          log "focus changed: text copied to the clipboard"
          $NOTIFY -t 4000 "Voice" "Focus changed: the text is in the clipboard" -i "$ICON"
        else
          log "typed: $REQUEST"
          type_into_focus "$REQUEST"
          $NOTIFY -t 2500 "Voice" "Typed: $REQUEST" -i "$ICON"
        fi
      else
        $NOTIFY -t 4000 "Voice" "''${REPLY:-Nothing to do}" -i "$ICON"
      fi
      exit 0
    fi

    i=0
    while [ "$i" -lt "$COUNT" ]; do
      ACTION=$(printf '%s' "$PLAN" | $JQ -r ".actions[$i].action")
      ARG=$(printf '%s' "$PLAN" | $JQ -r ".actions[$i].arg // empty")
      i=$((i + 1))
      log "run: $ACTION ''${ARG:+($ARG)}"
      case "$ACTION" in
        launch_brave)        go '^(brave-browser|Brave-browser)$' brave ;;
        launch_vscode)       go '^(code|Code|code-url-handler)$' code ;;
        launch_terminal)     go '^(com\.mitchellh\.ghostty|ghostty)$' ghostty ;;
        launch_terminal_new) ghostty >/dev/null 2>&1 & ;;
        terminal_run)        [ -n "$ARG" ] && run_in_terminal "$ARG" ;;
        terminal_in_project)
          DIR=$(project_dir "$ARG")
          if [ -n "$DIR" ]; then
            log "terminal in: $DIR"
            ghostty --working-directory="$DIR" >/dev/null 2>&1 &
          else
            log "project not found: $ARG"
            $NOTIFY -t 4000 "Voice command" "No project folder named \"$ARG\" under ~/codes, ~/dotfiles or ~/Documents" -i "$ICON"
          fi ;;
        launch_files)        go '^(nemo|Nemo)$' nemo ;;
        launch_audio_panel)  go '^(hyprpwcenter)$' hyprpwcenter ;;
        launch_notes)        ${quick-notes}/bin/quick-notes >/dev/null 2>&1 & ;;
        launch_spotify)      go '^(spotify|Spotify)$' spotify ;;
        launch_telegram)     go '^(telegram-desktop|org\.telegram\.desktop|TelegramDesktop|Telegram)$' Telegram ;;
        launch_ferdium)      go "$FERDIUM_RE" ${ferdium-scoped}/bin/ferdium-scoped ;;
        ferdium_service)
          case "$ARG" in
            [1-9]) need_ferdium; $WTYPE -M ctrl -k "$ARG" -m ctrl; sleep 0.8 ;;
          esac ;;
        launch_discord)      go '^(vesktop|Vesktop)$' vesktop ;;
        launch_keepassxc)    go '^(org\.keepassxc\.KeePassXC|keepassxc|KeePassXC)$' keepassxc ;;
        launch_joplin)       go '^(@joplin/app-desktop|joplin|Joplin|joplin-desktop)$' joplin-desktop ;;
        open_url)
          case "$ARG" in
            https://[A-Za-z0-9]*) printf '%s' "$ARG" | ${pkgs.gnugrep}/bin/grep -qE '^https://[A-Za-z0-9./_%+=&?#:-]+$' && { brave "$ARG" >/dev/null 2>&1 & } ;;
          esac ;;
        web_search)
          [ -n "$ARG" ] && { brave "https://www.google.com/search?q=$(printf '%s' "$ARG" | $JQ -sRr '@uri')" >/dev/null 2>&1 & } ;;
        type_text)           [ -n "$ARG" ] && type_into_focus "$ARG" ;;
        whatsapp_chat)       [ -n "$ARG" ] && { need_ferdium; log "whatsapp chat: $ARG"; open_whatsapp_chat "$ARG"; } ;;
        window_close)        hypr 'hl.dsp.window.close()' ;;
        window_fullscreen)   hypr 'hl.dsp.window.fullscreen({ mode = "fullscreen" })' ;;
        window_float)        hypr 'hl.dsp.window.float({ action = "toggle" })' ;;
        workspace)           is_ws "$ARG" && hypr "hl.dsp.focus({ workspace = $ARG })" ;;
        move_to_workspace)   is_ws "$ARG" && hypr "hl.dsp.window.move({ workspace = $ARG })" ;;
        scratchpad_toggle)   hypr 'hl.dsp.workspace.toggle_special("magic")' ;;
        media_play_pause)    ${pkgs.playerctl}/bin/playerctl play-pause ;;
        media_next)          ${pkgs.playerctl}/bin/playerctl next ;;
        media_previous)      ${pkgs.playerctl}/bin/playerctl previous ;;
        media_stop)          ${pkgs.playerctl}/bin/playerctl stop ;;
        volume_up)           swayosd-client --output-volume raise ;;
        volume_down)         swayosd-client --output-volume lower ;;
        volume_mute)         swayosd-client --output-volume mute-toggle ;;
        mic_mute)            swayosd-client --input-volume mute-toggle ;;
        brightness_up)       "$HOME/.config/waybar/scripts/brightness-sync.sh" raise ;;
        brightness_down)     "$HOME/.config/waybar/scripts/brightness-sync.sh" lower ;;
        screenshot_area)     grimblast --freeze copy area ;;
        screenshot_full)     grimblast --freeze copy output ;;
        lock_screen)         ${pkgs.systemd}/bin/loginctl lock-session ;;
        clipboard_history)   sh -c 'cliphist list | wofi --dmenu | cliphist decode | wl-copy' >/dev/null 2>&1 & ;;
        keyboard_layout_next) $HYPRCTL switchxkblayout all next >/dev/null 2>&1 ;;
        bluelight_toggle)    ${bluelight-toggle}/bin/bluelight-toggle ;;
        bluelight_off)       ${bluelight-off}/bin/bluelight-off ;;
        battery_mode_toggle) ${battery-mode}/bin/battery-mode ;;
        performance_mode_cycle) ${perf-mode}/bin/perf-mode ;;
        touchpad_toggle)     ${touchpad-toggle}/bin/touchpad-toggle ;;
        wifi_reconnect)      ${wifi-manage}/bin/wifi-manage reconnect ;;
        theme_day)           ${pkgs.systemd}/bin/systemctl --user start runtime-theme-day.service ;;
        theme_night)         ${pkgs.systemd}/bin/systemctl --user start runtime-theme-night.service ;;
        youtube_pip)         ${youtube-toggle}/bin/youtube-toggle ;;
        twitch_pip)          ${twitch-toggle}/bin/twitch-toggle ;;
        *)                   $NOTIFY -t 3000 "Voice command" "Unknown action ignored: $ACTION" -i "$ICON" ;;
      esac
      # Give a freshly launched app time to map before the next window action
      case "$ACTION" in launch_*) [ "$i" -lt "$COUNT" ] && sleep 1.5 ;; esac
    done
    $NOTIFY -t 3000 "Voice command" "''${REPLY:-Done}" -i "$ICON"
  '';

  # Voice dictation: one Copilot key press, speak, done. sox records while
  # a small RMS voice-activity loop watches the level (starts on speech,
  # stops after 2.5 s of silence, 60 s cap), the clip goes to Gemini 3.5
  # Transcribe and the text is typed into the focused window. A second press
  # stops the recording early. Language is auto-detected per utterance among
  # French, Portuguese and English (a one-word clip was once guessed as
  # Korean without the hint); "smart"
  # mode drops fillers and formats numbers. Requires the gemini_api_key sops
  # secret (paid tier: audio is not used for training).
  # The internal microphone has a large DC offset (about -25 % full scale
  # measured 2026-09-05), which defeats silence detection and wastes
  # headroom; the highpass filter removes it before both steps.
  # Saying only "send" presses Enter, "delete" clears the line. With a
  # terminal focused everything else is typed as spoken (the words are for
  # the shell or Claude Code). In other windows, or with --command (Ctrl
  # held with the key), it goes to voice-command, which runs it as an
  # instruction or types it.
  # Everything heard and done is appended to ~/.local/state/voice-terminal/<date>.log.
  # Do Not Disturb: toggle mako's do-not-disturb mode, optionally for N
  # minutes (a transient systemd timer turns it off again). Critical alerts
  # still show (see makoConf in lib/theme-configs.nix).
  dnd = pkgs.writeShellScriptBin "dnd" ''
    MAKOCTL=${pkgs.mako}/bin/makoctl
    UNIT=dnd-off
    minutes="''${1:-}"
    ${pkgs.systemd}/bin/systemctl --user stop "$UNIT.timer" >/dev/null 2>&1 || true
    if [ -n "$minutes" ]; then
      "$MAKOCTL" mode -a do-not-disturb >/dev/null
      ${pkgs.systemd}/bin/systemd-run --user --quiet --unit="$UNIT" --on-active="''${minutes}min" \
        "$MAKOCTL" mode -r do-not-disturb
      ${pkgs.libnotify}/bin/notify-send -u critical -t 2500 -i notifications-disabled "Do Not Disturb" "On for $minutes min"
    elif "$MAKOCTL" mode | ${pkgs.gnugrep}/bin/grep -qx do-not-disturb; then
      "$MAKOCTL" mode -r do-not-disturb >/dev/null
      ${pkgs.libnotify}/bin/notify-send -t 2000 -i notifications "Do Not Disturb" "Off"
    else
      "$MAKOCTL" mode -a do-not-disturb >/dev/null
      ${pkgs.libnotify}/bin/notify-send -u critical -t 2500 -i notifications-disabled "Do Not Disturb" "On (Super+Shift+D to turn off)"
    fi
    ${pkgs.procps}/bin/pkill -RTMIN+7 waybar 2>/dev/null || true
  '';

  voice-terminal = pkgs.writeShellScriptBin "voice-terminal" ''
    WTYPE="${pkgs.wtype}/bin/wtype"
    NOTIFY="${pkgs.libnotify}/bin/notify-send"
    REC="${pkgs.sox}/bin/rec"
    CURL="${pkgs.curl}/bin/curl"
    JQ="${pkgs.jq}/bin/jq"

    RUN_DIR="''${XDG_RUNTIME_DIR:-/tmp}/voice-terminal"
    mkdir -p "$RUN_DIR"
    PIDFILE="$RUN_DIR/record.pid"
    WAV="$RUN_DIR/record.wav"
    STATEFILE="$RUN_DIR/state"
    KEY_FILE="$HOME/.config/sops-nix/secrets/gemini_api_key"
    API="https://generativelanguage.googleapis.com/v1beta/interactions"
    LOG_DIR="$HOME/.local/state/voice-terminal"
    mkdir -p "$LOG_DIR"
    LOG="$LOG_DIR/$(${pkgs.coreutils}/bin/date +%F).log"
    log() { printf '%s %s\n' "$(${pkgs.coreutils}/bin/date '+%H:%M:%S')" "$*" >> "$LOG"; }

    # Waybar indicator (custom/voice, signal 6)
    set_state() {
      echo "$1" > "$STATEFILE"
      ${pkgs.procps}/bin/pkill -RTMIN+6 waybar 2>/dev/null || true
    }
    clear_state() {
      rm -f "$STATEFILE"
      ${pkgs.procps}/bin/pkill -RTMIN+6 waybar 2>/dev/null || true
    }

    # ── Second press while recording: stop early, the first process continues ──
    if [ -f "$PIDFILE" ]; then
      # Only mark: the recording loop drains the capture pipeline before it
      # stops, otherwise the last second of speech is lost (see below).
      touch "$RUN_DIR/manual-stop"
      exit 0
    fi

    # ── One clip at a time ──
    # A press while the previous clip is still transcribed or typed must not
    # start a new recording (2026-12-22 log: the recording had stopped on
    # silence, the press meant to stop it recorded 15 s of nothing).
    BUSY="$RUN_DIR/busy.pid"
    busy_pid=$(cat "$BUSY" 2>/dev/null)
    if [ -n "$busy_pid" ] && [ -r "/proc/$busy_pid/cmdline" ] \
       && tr '\0' ' ' < "/proc/$busy_pid/cmdline" | ${pkgs.gnugrep}/bin/grep -q 'voice-'; then
      $NOTIFY -t 1500 "Voice" "Still working on the last clip" -i "audio-input-microphone"
      exit 0
    fi

    if [ ! -s "$KEY_FILE" ]; then
      $NOTIFY -u critical -t 5000 "Voice" "No Gemini API key: add gemini_api_key with the 'secrets' command, then rebuild" -i "audio-input-microphone"
      exit 1
    fi

    # --command (Ctrl held with the Copilot key): always ask voice-command.
    # Default: with a terminal focused the words are typed as spoken.
    MODE="''${1:-auto}"
    HYPRCTL="${hyprlandPkg}/bin/hyprctl"
    TERMINAL_RE='^(com\.mitchellh\.ghostty|ghostty|Alacritty|kitty|foot)$'
    # The window focused now is the one the text is for (checked again
    # before anything is typed).
    TARGET=$($HYPRCTL activewindow -j 2>/dev/null | $JQ -r '"\(.address // "") \(.class // "")"' 2>/dev/null)
    TARGET_ADDR="''${TARGET%% *}"
    TARGET_CLASS="''${TARGET#* }"

    # ── Pause whatever is playing so the microphone only hears you ──
    PLAYERCTL="${pkgs.playerctl}/bin/playerctl"
    PAUSED=""
    for player in $($PLAYERCTL -l 2>/dev/null); do
      if [ "$($PLAYERCTL -p "$player" status 2>/dev/null)" = "Playing" ]; then
        $PLAYERCTL -p "$player" pause 2>/dev/null && PAUSED="$PAUSED $player"
      fi
    done
    # Players without MPRIS (games, calls, some web pages) cannot be paused:
    # mute the speakers while listening so the microphone only hears you.
    WPCTL="${pkgs.wireplumber}/bin/wpctl"
    WAS_MUTED=0
    $WPCTL get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | ${pkgs.gnugrep}/bin/grep -q MUTED && WAS_MUTED=1
    resume_players() {
      [ "$WAS_MUTED" -eq 0 ] && $WPCTL set-mute @DEFAULT_AUDIO_SINK@ 0 2>/dev/null
      for player in $PAUSED; do $PLAYERCTL -p "$player" play 2>/dev/null; done
    }
    [ -n "$PAUSED" ] && log "paused:$PAUSED"

    # ── Record until silence ──
    # The internal microphone is quiet (speech RMS 1-3 %, room noise 0.2-0.3 %
    # after the highpass, measured 2026-09-05) and its ADC gain controls do
    # not apply to it, so sox's per-sample silence effect misfires. Instead:
    # record raw, and every 0.25 s measure the RMS of the last window after a
    # highpass over the whole file (removes the DC offset without the step
    # transient a per-window filter would add). Speech = window above
    # SPEECH_ON; stop after SILENCE_S of windows below SPEECH_OFF once speech
    # was heard. Second key press stops early. Gives up after MAX_WAIT_S.
    RAW="$RUN_DIR/record.raw"
    # Levels measured 2026-09-05 on this microphone (after the highpass):
    # room noise 0.002-0.003 RMS, speech 0.005-0.03. Windows are 0.5 s so a
    # soft syllable between two louder ones does not read as silence.
    SPEECH_ON=0.006
    # In a quiet room the start level follows the room noise down to this
    # floor: soft speech between 0.004 and 0.006 never started a clip.
    SPEECH_ON_MIN=0.004
    SPEECH_OFF=0.0035
    # Thinking pauses inside a request ("computer ... go to ... brave") run
    # 1.5-2 s; 1.5 s cut sentences after the first words.
    SILENCE_S=2.5
    MAX_WAIT_S=45
    MAX_TOTAL_S=60
    SOX="${pkgs.sox}/bin/sox"
    RAWFMT="-t raw -r 16000 -c 1 -b 16 -e signed"
    rm -f "$RAW" "$WAV" "$RUN_DIR/manual-stop"
    # Mute the speakers before the capture starts, so the microphone only
    # hears you and the clip holds no mute click (unmuted in resume_players)
    [ "$WAS_MUTED" -eq 0 ] && $WPCTL set-mute @DEFAULT_AUDIO_SINK@ 1 2>/dev/null
    # --buffer 4096: sox otherwise flushes 0.5 s blocks about 1 s late, so
    # the level loop and an early stop would miss the last second of speech.
    ${pkgs.coreutils}/bin/timeout -s INT "$MAX_TOTAL_S" "$REC" -q --buffer 4096 $RAWFMT "$RAW" 2>/dev/null &
    REC_PID=$!
    echo "$REC_PID" > "$PIDFILE"
    set_state "recording"
    log "start: listening"
    $NOTIFY -t 1500 "Voice" "Listening..." -i "audio-input-microphone"

    started=0
    silent=0
    elapsed=0
    noise=""
    reason="silence"
    while kill -0 "$REC_PID" 2>/dev/null; do
      sleep 0.25
      elapsed=$(${pkgs.gawk}/bin/awk -v e="$elapsed" 'BEGIN{print e + 0.25}')
      if [ -f "$RUN_DIR/manual-stop" ]; then
        # The pulse capture path delivers audio about a second late; an
        # immediate stop dropped the end of every sentence ("open a new
        # terminal and" lost "go into booth", 2026-09-05 log).
        sleep 1.5
        kill -INT "$REC_PID" 2>/dev/null
        break
      fi
      # Skip the first half second: the highpass settles on the DC offset there
      [ "$(stat -c %s "$RAW" 2>/dev/null || echo 0)" -ge 16000 ] || continue
      rms=$($SOX $RAWFMT "$RAW" -n highpass 100 trim -0.5 stat 2>&1 | ${pkgs.gawk}/bin/awk '/RMS +amplitude/ {print $3}')
      [ -n "$rms" ] || continue
      if [ "$started" -eq 0 ]; then
        # Room noise = the quietest window so far. Start level = 2.5 x noise,
        # kept between SPEECH_ON_MIN and SPEECH_ON.
        noise=$(${pkgs.gawk}/bin/awk -v r="$rms" -v n="$noise" 'BEGIN{print (n == "" || r + 0 < n + 0) ? r : n}')
        on=$(${pkgs.gawk}/bin/awk -v n="$noise" -v lo="$SPEECH_ON_MIN" -v hi="$SPEECH_ON" 'BEGIN{t = 2.5 * n; if (t < lo) t = lo; if (t > hi) t = hi; print t}')
        if ${pkgs.gawk}/bin/awk -v r="$rms" -v t="$on" 'BEGIN{exit !(r > t)}'; then
          started=1
          log "speech: detected at ''${elapsed}s (rms $rms, start level $on)"
        elif ${pkgs.gawk}/bin/awk -v e="$elapsed" -v m="$MAX_WAIT_S" 'BEGIN{exit !(e >= m)}'; then
          reason="timeout"
          kill -INT "$REC_PID" 2>/dev/null
        fi
      elif ${pkgs.gawk}/bin/awk -v r="$rms" -v t="$SPEECH_OFF" 'BEGIN{exit !(r < t)}'; then
        silent=$(${pkgs.gawk}/bin/awk -v s="$silent" 'BEGIN{print s + 0.25}')
        if ${pkgs.gawk}/bin/awk -v s="$silent" -v m="$SILENCE_S" 'BEGIN{exit !(s >= m)}'; then
          kill -INT "$REC_PID" 2>/dev/null
        fi
      else
        silent=0
      fi
    done
    wait "$REC_PID" 2>/dev/null
    # Busy from here until this process (or the voice-command it becomes)
    # exits; written before the pid file goes so no press slips in between.
    echo "$$" > "$BUSY"
    rm -f "$PIDFILE"
    resume_players
    [ -f "$RUN_DIR/manual-stop" ] && reason="key press"
    rm -f "$RUN_DIR/manual-stop"

    # Decide on the whole clip, not on the live loop: an early key press can
    # stop the recorder before the loop has seen the last second of speech.
    RAW_BYTES=$(stat -c %s "$RAW" 2>/dev/null || echo 0)
    PEAK=0
    [ "$RAW_BYTES" -ge 16000 ] && PEAK=$($SOX $RAWFMT "$RAW" -n highpass 100 trim 0.3 stat 2>&1 | ${pkgs.gawk}/bin/awk '/Maximum amplitude/ {print $3}')
    # Speech = the loop heard some, or the clip peaks above 0.03. The peak
    # alone threw away soft speech the loop had detected.
    if [ "$RAW_BYTES" -lt 16000 ] || { [ "$started" -eq 0 ] && ! ${pkgs.gawk}/bin/awk -v p="''${PEAK:-0}" 'BEGIN{exit !(p > 0.03)}'; }; then
      [ "$RAW_BYTES" -gt 0 ] && $SOX $RAWFMT "$RAW" "$LOG_DIR/last.wav" highpass 100 2>/dev/null
      rm -f "$RAW"
      clear_state
      log "stop ($reason): no speech in $(( RAW_BYTES / 32000 ))s, peak ''${PEAK:-0} (clip kept in $LOG_DIR/last.wav)"
      $NOTIFY -t 2000 "Voice" "Nothing recorded" -i "audio-input-microphone"
      exit 0
    fi
    # Highpass removes the microphone's DC offset before sending; the first
    # 50 ms hold its settling click and are cut. Then the clip is raised so
    # its peak sits near -3 dBFS, at most x16 (+24 dB): this microphone
    # delivers speech around -30 dBFS. A copy of what is sent is kept.
    CLEAN="$RUN_DIR/clean.wav"
    $SOX $RAWFMT "$RAW" "$CLEAN" highpass 100 trim 0.05 2>/dev/null
    rm -f "$RAW"
    GAIN=$($SOX "$CLEAN" -n stat 2>&1 | ${pkgs.gawk}/bin/awk '
      /Maximum amplitude/ { mx = $3 } /Minimum amplitude/ { mn = -$3 }
      END { p = (mx > mn) ? mx : mn; g = (p > 0) ? 0.7 / p : 1
            if (g > 16) g = 16; if (g < 1) g = 1; printf "%.2f", g }')
    $SOX "$CLEAN" "$WAV" vol "''${GAIN:-1}" 2>/dev/null
    rm -f "$CLEAN"
    cp -f "$WAV" "$LOG_DIR/last.wav" 2>/dev/null
    log "stop ($reason): $(( RAW_BYTES / 32000 ))s recorded, peak $PEAK, gain x''${GAIN:-1}"

    set_state "transcribing"
    T0=$(${pkgs.coreutils}/bin/date +%s%N)
    REQ="$RUN_DIR/request.json"
    RESP="$RUN_DIR/response.json"
    ${pkgs.coreutils}/bin/base64 -w0 "$WAV" > "$RUN_DIR/audio.b64"
    $JQ -n --rawfile audio "$RUN_DIR/audio.b64" \
      '{model: "gemini-3.5-transcribe",
        input: [{type: "audio", data: $audio, mime_type: "audio/wav"}],
        generation_config: {transcription_config: {mode: "smart", language_codes: ["fr-FR", "pt-PT", "en-US"]}}}' > "$REQ"
    # Key as a header file, not an argument (see voice-command)
    HTTP=$($CURL -sS -m 60 -o "$RESP" -w '%{http_code}' -X POST "$API" \
      -H @<(printf 'x-goog-api-key: %s\n' "$(cat "$KEY_FILE" 2>/dev/null)") \
      -H "Content-Type: application/json" --data-binary @"$REQ")
    rm -f "$WAV" "$REQ" "$RUN_DIR/audio.b64"
    clear_state
    log "transcribe http=$HTTP in $(( ($(${pkgs.coreutils}/bin/date +%s%N) - T0) / 1000000 ))ms"

    if [ "$HTTP" != "200" ]; then
      ERR=$($JQ -r '.error.message // empty' "$RESP" 2>/dev/null | cut -c1-120)
      rm -f "$RESP"
      log "error: $ERR"
      $NOTIFY -u critical -t 5000 "Voice" "Transcription failed (HTTP ''${HTTP:-0}) ''${ERR:+: $ERR}" -i "audio-input-microphone"
      exit 1
    fi
    TEXT=$($JQ -r '[.steps[]?.content[]? | select(.type == "text") | .text] | join(" ")' "$RESP" 2>/dev/null \
      | tr '\n' ' ' | ${pkgs.gnused}/bin/sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
    rm -f "$RESP"
    log "text: $TEXT"
    if [ -z "$TEXT" ]; then
      $NOTIFY -t 2000 "Voice" "Heard nothing" -i "audio-input-microphone"
      exit 0
    fi

    # Command matching is case/punctuation-insensitive
    # and looks at the whole utterance: "send me the file" is dictation,
    # only "send" alone presses Enter.
    LOWER=$(printf '%s' "$TEXT" | tr '[:upper:]' '[:lower:]' | tr -d '.,!?' | ${pkgs.gnused}/bin/sed 's/^[[:space:]]*//; s/[[:space:]]*$//')

    # The text is for the window that had focus when the recording started.
    # Transcription takes seconds: after a focus change no key goes to the
    # new window, the text lands in the clipboard instead.
    focus_kept() {
      [ -z "$TARGET_ADDR" ] && return 0
      [ "$($HYPRCTL activewindow -j 2>/dev/null | $JQ -r '.address // ""')" = "$TARGET_ADDR" ]
    }

    case "$LOWER" in
      send)
        if focus_kept; then
          log "action: Enter"
          $WTYPE -k Return
        else
          log "send ignored: focus changed"
          $NOTIFY -t 3000 "Voice" "Focus changed: Enter not sent" -i "audio-input-microphone"
        fi
        ;;
      delete)
        if focus_kept; then
          log "action: clear line"
          $WTYPE -M ctrl -k u -m ctrl
        else
          log "delete ignored: focus changed"
          $NOTIFY -t 3000 "Voice" "Focus changed: nothing cleared" -i "audio-input-microphone"
        fi
        ;;
      *)
        if [ "$MODE" != "--command" ] && printf '%s' "$TARGET_CLASS" | ${pkgs.gnugrep}/bin/grep -qE "$TERMINAL_RE"; then
          # Terminal: the words are for the program running there (a shell,
          # Claude Code). Typed as spoken: voice-command would treat "fix
          # the bug" or "delete the logs" as a desktop instruction it cannot
          # run and type nothing. Never followed by Enter; control
          # characters become spaces (wtype presses Enter for a line break).
          if focus_kept; then
            log "typed (terminal): $TEXT"
            printf '%s' "$TEXT" | LC_ALL=C tr '\000-\037\177' ' ' | $WTYPE -
          else
            printf '%s' "$TEXT" | ${pkgs.wl-clipboard}/bin/wl-copy
            log "focus changed: text copied to the clipboard"
            $NOTIFY -t 4000 "Voice" "Focus changed: the text is in the clipboard" -i "audio-input-microphone"
          fi
        else
          # voice-command decides: instruction -> actions, otherwise typed
          VOICE_TARGET_ADDR="$TARGET_ADDR" exec ${voice-command}/bin/voice-command "$TEXT"
        fi
        ;;
    esac
  '';
in
{
  inherit
    youtube-toggle
    twitch-toggle
    youtube-pip-dock-toggle
    twitch-pip-dock-toggle
    pip-dock-toggle
    bluelight-toggle
    bluelight-off
    bluelight-auto
    perf-mode
    perf-mode-auto
    perf-mode-daemon
    quick-notes
    hypr-keys
    sysinfo-panel
    wifi-manage
    youtube-opacity-daemon
    twitch-opacity-daemon
    battery-mode
    touchpad-toggle
    monitor-toggle
    hypr-current-workspace-launch
    ferdium-current-workspace
    vesktop-current-workspace
    spotify-current-workspace
    telegram-current-workspace
    keepassxc-current-workspace
    joplin-current-workspace
    bruno-current-workspace
    rustdesk-current-workspace
    dnd
    voice-terminal
    voice-command
    ;
}

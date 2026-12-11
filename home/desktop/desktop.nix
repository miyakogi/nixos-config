{ ... }: {
  xdg.desktopEntries = {
    "Video" = {
      name = "Video (Chrome)";
      genericName = "Video player on chrome with gamescope";
      type = "Application";
      icon = "com.google.Chrome";
      exec = "env DRI_PRIME=1 RADV_PERFTEST=ngg,rt,nggc,ge,ngg_culling RADV_DEBUG=novrs,nosam MESA_VK_WSI_PRESENT_MODE=immediate ENABLE_GAMESCOPE_WSI=0 RADV_THREAD_TRACE=1 gamescope -f -w 1920 -r 60 -h 1080 -W 3840 -H 2160 --framerate-limit 60 --filter fsr --sharpness 10 --expose-wayland --backend wayland --cursor-scale-height 1 --prefer-vk-device=1002:73bf -- flatpak run --branch=stable --arch=x86_64 --command=/app/bin/chrome --file-forwarding com.google.Chrome --enable-features=Vulkan --ozone-platform=x11";
    };
    "Zen-Main" = {
      name = "Zen (Main)";
      type = "Application";
      icon = "app.zen_browser.zen";
      exec = ''flatpak run --branch=stable --arch=x86_64 --command=launch-script.sh --file-forwarding app.zen_browser.zen -P "Default (release)" --name zen-main'';
    };
    "Zen-Sub" = {
      name = "Zen (Sub)";
      type = "Application";
      icon = "app.zen_browser.zen";
      exec = "flatpak run --branch=stable --arch=x86_64 --command=launch-script.sh --file-forwarding app.zen_browser.zen -P Sub --name zen-sub";
    };
    "org.chromium.Chromium" = {
      name = "Chromium";
      type = "Application";
      icon = "org.chromium.Chromium";
      exec = "flatpak run --branch=stable --arch=x86_64 --command=/app/bin/chromium --file-forwarding org.chromium.Chromium --ozone-platform=wayland --enable-features=VaapiVideoDecoder,VaapiIgnoreDriverChecks,UseOzonePlatform,Vulkan --disable-backgrounding-occluded-windows --disable-renderer-backgrounding --disable-background-timer-throttling --disable-features=CalculateNativeWinOcclusion,IntensiveWakeUpThrottling @@u %U @@";
    };
    "io.capacities.app" = {
      name = "Capacities";
      type = "Application";
      icon = "capacities";
      comment = "Capacities";
      categories = [ "Education" ];
      mimeType = [ "x-scheme-handler/capacities" ];
      exec = "capacities --disable-dev-shm-usage --force-device-scale-factor=1.5 --ozone-platform=wayland %U";
      settings.StartupWMClass = "io.capacities.app";
    };
    "ai.opencode.desktop" = {
      name = "OpenCode (Desktop)";
      type = "Application";
      icon = "opencode-desktop";
      exec = "opencode-desktop --force-device-scale-factor=1.75 --ozone-platform=wayland --disable-smooth-scrolling";
    };
    # GMetronome (flatpak)
    "org.gnome.gitlab.dqpb.GMetronome" = {
      name = "GMetronome";
      type = "Application";
      icon = "org.gnome.gitlab.dqpb.GMetronome";
      exec = "flatpak run --branch=stable --arch=x86_64 --command=gmetronome --env=GDK_SCALE=2 --env=GDK_DPI_SCALE=2.0 org.gnome.gitlab.dqpb.GMetronome";
    };
    # Ardour's JACK backend links libjack.so.0 from JACK2 and expects a real
    # jackd; pw-jack puts PipeWire's libjack ahead of it in LD_LIBRARY_PATH.
    "ardour9" = {
      name = "Ardour";
      comment = "Ardour Digital Audio Workstation";
      categories = [
        "AudioVideo"
        "Audio"
        "AudioVideoEditing"
      ];
      icon = "ardour9";
      exec = "pw-jack ardour9";
      mimeType = [ "application/x-ardour" ];
      settings = {
        StartupWMClass = "Ardour";
        X-NSM-Capable = "true";
        X-NSM-Exec = "pw-jack ardour9";
      };
    };
    "spotify-player" = {
      name = "Spotify Player";
      type = "Application";
      icon = "com.spotify.Client";
      exec = ''wezterm start --class spotify-player zmx attach spotify-player bash -c "sleep 0.3s && spotify_player"'';
    };
    "herdr" = {
      name = "Herdr";
      type = "Application";
      exec = "ghostty --class=herdr.herdr -e herdr";
    };
    # dtty (SDL) otherwise holds a Wayland idle inhibitor, blocking swayidle
    "dtty" = {
      name = "dtty";
      genericName = "Terminal";
      comment = "Simple terminal emulator on libghostty-vt";
      type = "Application";
      icon = "utilities-terminal";
      exec = "env SDL_VIDEO_ALLOW_SCREENSAVER=1 dtty";
      categories = [
        "System"
        "TerminalEmulator"
      ];
      settings.Keywords = "terminal;shell;pty;";
    };
  };
}

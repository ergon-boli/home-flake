{
  config,
  pkgs,
  ...
}: {
  # Add Fish plugins
  home.packages = [pkgs.fishPlugins.done];

  programs.fish = {
    enable = true;
    plugins = [
      # Must sort before nix-env (plugin-0... < plugin-n...) so it runs first.
      # Fish's ls function auto-detects color support by probing `ls -G /` on
      # startup. This probe hangs on macOS (likely an automounted volume under /
      # is slow to stat). Pre-setting these variables skips the detection.
      {
        name = "00-ls-command-fix";
        src = pkgs.writeTextDir "conf.d/00-ls-command-fix.fish" ''
          set -g __fish_ls_command ls
          set -g __fish_ls_color_opt -G
          set -g __fish_ls_indicators_opt -F
        '';
      }
      # Need this when using Fish as a default macOS shell in order to pick
      # up ~/.nix-profile/bin
      {
        name = "nix-env";
        src = pkgs.fetchFromGitHub {
          owner = "lilyball";
          repo = "nix-env.fish";
          rev = "00c6cc762427efe08ac0bd0d1b1d12048d3ca727";
          sha256 = "1hrl22dd0aaszdanhvddvqz3aq40jp9zi2zn0v1hjnf7fx4bgpma";
        };
      }
    ];
    shellInit = ''
      # Set syntax highlighting colours; var names defined here:
      # http://fishshell.com/docs/current/index.html#variables-color
      set fish_color_autosuggestion brblack
      source ~/.config/fish/environment
      zoxide init fish | source
    '';
    shellInitLast = ''
      zoxide init fish | source
    '';
    shellAliases = {
      # safety
      rm = "rm -i";
      cp = "cp -i";
      mv = "mv -i";

      # convenience
      mkdir = "mkdir -p";
      du = "du -hs";
      sha256 = "shasum -a 256 ";
      m2j = "pbpaste | pandoc --from markdown --to jira | pbcopy";

      # replace some defaults
      cat = "bat";
      l = "eza";
      la = "eza -alg";
      ll = "eza -lg";

      # cd to important dirs
      DL = "cd ~/Downloads";
      nd = "cd ~/Documents/NAS/docu";
      wk = "cd ~/work";
      pj = "cd $WORKSPACE/$PROJECT";
      te = "cd $WORKSPACE/taifun-evergreen";
      eas = "cd $WORKSPACE/eas";
      jet = "cd $WORKSPACE/jet";
      jtt = "cd $WORKSPACE/jtt";
      lib = "cd $WORKSPACE/ergon-lib";
      tts = "cd $WORKSPACE/tts";
      md = "set -g PROJECT taifun-evergreen/mnet && set -g WORKSPACE $WORKSPACES/mnet/devel/ && te";
      mt = "set -g PROJECT taifun-evergreen/mnet && set -g WORKSPACE $WORKSPACES/mnet/test/ && te";
      mp = "set -g PROJECT taifun-evergreen/mnet && set -g WORKSPACE $WORKSPACES/mnet/prod/ && te";
      dts = "set -g PROJECT dtst && set -g WORKSPACE $WORKSPACES/dtst/devel/ && pj";
      wg = "cd ~/work/git_projects";
      AD = "cd $WORKSPACES/mnet/agent_data";
      gaf = "ws; and git-all fetch; and te";
      gap = "ws; and git-all pull; and te";
      gspp = "git stash && git pull && git stash pop";

      # edit important files
      sshc = "bbedit ~/.ssh/config";

      # Misc
      flush_dns = "sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder";

      # Nix -- see modules/nixBase.nix for the hm* aliases
      NH = "cd ${config.nix.hmConfigDir}";
      HF = "cd ${config.nix.hmConfigDir}/${config.nix.hmBaseFlake}";
    };
    # Abbreviate commonly used functions
    # An abbreviation will expand after <space> or <Enter> is hit
    shellAbbrs = {
      b = "bat";
      bug = "brew upgrade --greedy";
      d = "diskutil";
      g = "git";
      ga = "git add";
      gaa = "git add --all";
      gb = "git branch";
      gc = "git commit";
      gca = "git commit --amend";
      gcam = "git commit -a -m";
      gcan = "git commit --amend --no-edit";
      gcb = "git checkout -b";
      gcl = "git clone";
      gcm = "git commit -m";
      gco = "git checkout";
      gcp = "git cherry-pick";
      gd = "git diff";
      gds = "git diff --staged";
      gf = "git fetch";
      gl = "git log --graph --oneline --decorate";
      glp = "git prettylog";
      gp = "git pull";
      gpf = "git push --force-with-lease";
      gph = "git push";
      gr = "git reset";
      gra = "git rebase --abort";
      grb = "git rebase";
      grc = "git rebase --continue";
      grH = "git reset --hard";
      gri = "git rebase -i";
      grs = "git restore --staged";
      grst = "git restore";
      gs = "git status";
      gsp = "git stash pop";
      gst = "git stash";
      gsts = "git stash show -p";
      gstx = "git stash drop";
      gsw = "git switch";
      gswc = "git switch -c";
      gt = "git tag";
      gus = "git restore --staged";
      guc = "git reset --soft HEAD~1";
      hd = "hunk diff";
      # jj equivalents of the git abbreviations above
      j = "jj";
      jab = "jj abandon";
      jb = "jj bookmark";
      jbs = "jj bookmark set";
      jc = "jj commit";
      jcl = "jj git clone --colocate";
      jcm = "jj commit -m";
      jd = "jj diff";
      jdm = "jj describe -m";
      jdn = "jj diff --name-only --no-pager -r";
      jdo = "jj diff --from 'trunk()'";
      je = "jj edit";
      jf = "jj git fetch";
      jn = "jj new";
      jp = "jj git push";
      jr = "jj restore";
      jrb = "jj rebase";
      js = "jj st";
      jsp = "jj split";
      jsq = "jj squash";
      jss = "jj show --summary --no-pager";
      jsum = "jj squash --use-destination-message";
      ju = "jj undo";
      v = "vim";
      yss = "yabai --start-service";
      yos = "yabai --stop-service";
      yrs = "yabai --restart-service";
    };
    functions = {
      git-all = {
        description = "Run a git command in every git/jj repo below the current directory; pull fetches jj repos";
        body = ''
          for dir in */
              set dir (string trim -r -c / -- $dir)
              if test -d $dir/.jj
                  set branch (jj -R $dir log --no-graph -r 'heads(::@ & bookmarks())' -T 'bookmarks.join(" ")' 2>/dev/null)
                  if test "$argv[1]" = pull
                      set result (jj -R $dir git fetch 2>&1)
                  else
                      set result (git -C $dir $argv 2>&1)
                  end
              else if test -e $dir/.git
                  set branch (git -C $dir branch --show-current)
                  set result (git -C $dir $argv 2>&1)
              else
                  continue
              end
              echo -n "--- "(set_color -o yellow)$dir(set_color normal)" on "(set_color magenta)\ue0a0" $branch"(set_color normal)": "
              printf '%s\n' $result
          end
        '';
      };
      ws = {
        description = "cd to the current workspace, inferring it from the current directory if unset";
        body = ''
          if not set -q WORKSPACE
              set -l root (string escape --style=regex -- (string trim -r -c / -- "$WORKSPACES"))
              set -l inferred (string match -r -- "^$root/[^/]+/[^/]+" $PWD)
              if test -z "$root"; or test -z "$inferred"
                  echo "ws: \$WORKSPACE is not set and $PWD is not inside a workspace under \$WORKSPACES" >&2
                  return 1
              end
              set -g WORKSPACE $inferred/
          end
          cd $WORKSPACE
        '';
      };
      fish_greeting = {
        description = "Greeting to show when starting a fish shell";
        body = "";
      };
      mkdcd = {
        description = "Make a directory tree and enter it";
        body = "mkdir -p $argv[1]; and cd $argv[1]";
      };
      yabai-hash-update = {
        description = "Updates the hash string in the yabai sudoers file";
        body = ''
          set hashString "$(whoami) ALL=(root) NOPASSWD: sha256:$(shasum -a 256 $(which yabai) | cut -d ' ' -f 1) $(which yabai) --load-sa"
          sudo rm /private/etc/sudoers.d/yabai
          echo $hashString | sudo tee -a /private/etc/sudoers.d/yabai
          sudo chmod +x /private/etc/sudoers.d/yabai
        '';
      };
      copy_aoc_template = {
        description = "Prepare the AoC files for today, or for tomorrow from 7 a.m. on";
        body = ''
          if not test -f src/template.rs
              echo "copy_aoc_template: no src/template.rs here, run it in a year folder" >&2
              return 1
          end
          set -l day (date +%d)
          if test (date +%-H) -gt 6
              set day (date -v+1d +%d)
          end
          if test -e src/day$day.rs
              echo "copy_aoc_template: src/day$day.rs already exists" >&2
              return 1
          end
          command cp src/template.rs src/day$day.rs
          and sed -i "" "s/01/$day/g" src/day$day.rs
          and touch input/day$day.txt
          and echo "pub mod day$day;" >> src/lib.rs
        '';
      };
      download_aoc_input = {
        description = "Download today's AoC input";
        body = ''
          curl --fail https://adventofcode.com/(date +%Y)/day/(date +%-d)/input \
            -o input/day(date +%d).txt \
            --cookie "session=$(cat ~/.aoc-session)" \
            --user-agent 'shrugalic (Github) via curl'
        '';
      };
      hunk-walk = {
        description = "Review each commit of a jj revset in hunk, oldest first";
        body = ''
          set -l revset 'trunk()..@'
          if test (count $argv) -gt 0
              set revset $argv[1]
          end
          for c in (jj log -r $revset --no-graph --reversed -T 'change_id.short() ++ "\n"')
              echo
              jj log -r $c --no-graph -T 'change_id.short() ++ " " ++ description'
              echo
              read -l -P '[Enter] review · [s]kip · [q]uit > ' action
              switch $action
                  case q
                      return
                  case s
                      continue
              end
              hunk show $c; or break
          end
        '';
      };
      jj-walk = {
        description = "Review each commit of a jj revset via jj show (delta pager), oldest first";
        body = ''
          set -l revset 'trunk()..@'
          if test (count $argv) -gt 0
              set revset $argv[1]
          end
          for c in (jj log -r $revset --no-graph --reversed -T 'change_id.short() ++ "\n"')
              echo
              jj log -r $c --no-graph -T 'change_id.short() ++ " " ++ description.first_line() ++ "\n"'
              echo
              read -l -P '[Enter] review · [s]kip · [q]uit > ' action
              switch $action
                  case q
                      return
                  case s
                      continue
              end
              jj show $c; or break
          end
        '';
      };
    };
  };
}

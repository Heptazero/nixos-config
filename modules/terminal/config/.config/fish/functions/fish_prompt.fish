# fish_prompt：配色由 shared/palette.nix 生成（conf.d/colors.fish）
function fish_prompt
    set -l code $status
    set -l cwd (prompt_pwd)

    # 当前目录
    set_color --bold $c_dir
    echo -n $cwd

    # git 分支（在仓库里时）
    set -l branch (git branch --show-current 2>/dev/null)
    if test -n "$branch"
        set_color $c_git
        echo -n ' '
        set_color $c_branch
        echo -n " $branch"
    end

    # 换行，提示符：正常霓虹青 / 失败红
    set_color normal
    echo
    if test $code -eq 0
        set_color $c_prompt
    else
        set_color $c_err
    end
    echo -n '❯ '
    set_color normal
end

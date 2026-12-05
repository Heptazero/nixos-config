# fish_prompt：Nord 配色 + Nerd Font 箭头
function fish_prompt
    set -l code $status
    set -l cwd (prompt_pwd)

    # 当前目录：Monokai 蓝加粗
    set_color --bold 66d9ef
    echo -n $cwd

    # git 分支（在仓库里时）
    set -l branch (git branch --show-current 2>/dev/null)
    if test -n "$branch"
        set_color 75715e
        echo -n ' '
        set_color f4bf75
        echo -n " $branch"
    end

    # 换行，提示符：成功绿 / 失败粉
    set_color normal
    echo
    if test $code -eq 0
        set_color a6e22e
    else
        set_color f92672
    end
    echo -n '❯ '
    set_color normal
end

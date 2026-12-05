# fish_prompt：Nord 配色 + Nerd Font 箭头
function fish_prompt
    set -l code $status
    set -l cwd (prompt_pwd)

    # 当前目录：青色加粗
    set_color --bold 88c0d0
    echo -n $cwd

    # git 分支（在仓库里时）
    set -l branch (git branch --show-current 2>/dev/null)
    if test -n "$branch"
        set_color 4c566a
        echo -n ' '
        set_color ebcb8b
        echo -n " $branch"
    end

    # 换行，提示符：成功绿 / 失败红
    set_color normal
    echo
    if test $code -eq 0
        set_color a3be8c
    else
        set_color bf616a
    end
    echo -n '❯ '
    set_color normal
end

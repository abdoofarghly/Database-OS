#!/usr/bin/bash
LC_COLLATE=C
shopt -s extglob
mkdir -p ~/.DBMS
export PS3="MY Database Engine >> "


valid_name() {
    [[ $1 =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]
}


user_input() {
    local input="${1// /_}"
    if valid_name "$input"; then
        echo "$input"
    else
        echo "invalid"
    fi
}

# Validating if the input data is int or string 
validate_type() {
    local val=$1
    local type=$2
    case $type in
        int) [[ $val =~ ^[0-9]+$ ]] ;;
        string) [[ $val =~ ^[A-Za-z0-9_]+$ ]] ;;
        *) return 1 ;;
    esac
}

# Main Menu
db_menu() {
    while true; do
        select choice in "Create DB" "List DBs" "Connect DB" "Delete DB" "Exit"; do
            case $REPLY in
                1)
                #validate the name of the database 
                    read -p "DB name: " dbname
                    db=$(user_input "$dbname")
                    [[ $db == "invalid" ]] && echo "Invalid name." && break
                    if [[ -d ~/.DBMS/$db ]]; then
                        echo "DB exists."
                    else
                        mkdir ~/.DBMS/$db
                        echo "Database '$db' created."
                    fi
                    break
                    ;;
                2)
                    echo " Available Databases:"
                    ls -F ~/.DBMS | grep '/' | tr '/' ' '
                    break
                    ;;
                3)
                    read -p "DB name: " dbname
                    db=$(user_input "$dbname")
                    [[ $db == "invalid" ]] && echo "Invalid name." && break
                    if [[ -d ~/.DBMS/$db ]]; then
                        cd ~/.DBMS/$db
                        export PS3="DB [$db] >> "
                        table_menu "$db"
                    else
                        echo "DB not found."
                    fi
                    break
                    ;;
                4)
                    read -p "DB name: " dbname
                    db=$(user_input "$dbname")
                    [[ $db == "invalid" ]] && echo "Invalid name." && break
                    if [[ -d ~/.DBMS/$db ]]; then
                        rm -r ~/.DBMS/$db
                        echo "Database '$db' deleted."
                    else
                        echo "DB not found."
                    fi
                    break
                    ;;
                5) return ;;  
                *) echo "Invalid choice."; break ;;
            esac
        done
    done
}
# tables menu
table_menu() {
    while true; do
        select choice in "Create Table" "List Tables" "Connect Table" "Delete Table" "Back"; do
            case $REPLY in
                1)
                    create_table
                    break
                    ;;
                2)
                    echo " Available Tables:"
                    ls -p | grep -v /
                    break
                    ;;
                3)
                    read -p "Table name: " tabname
                    t=$(user_input "$tabname")
                    if [[ $t == "invalid" ]]; then
                        echo " Invalid name."
                        break
                    fi
                    if [[ -f $t ]]; then
                        export PS3="Table [$t] >> "
                        row_menu "$t"
                    else
                        echo "Table not found."
                    fi
                    break
                    ;;
                4)
                    read -p "Table name: " tabname
                    t=$(user_input "$tabname")
                    if [[ $t == "invalid" ]]; then
                        echo " Invalid name."
                        break
                    fi
                    if [[ -f $t ]]; then
                        rm "$t"
                        echo " Table '$t' deleted."
                    else
                        echo "Table not found."
                    fi
                    break
                    ;;
                5)
                    cd ~
                    export PS3="MY Database Engine >> "
                    return
                    ;;
                *)
                    echo "Invalid choice."
                    break
                    ;;
            esac
        done
    done
}

create_table() {
    while true; do
        read -p "Table name: " tabname
        tname=$(user_input "$tabname")

        if [[ "$tname" == "invalid" ]]; then
            echo " Invalid name. Try again."
            continue
        fi

        if [[ -f "$tname" ]]; then
            echo "Table '$tname' already exists. Choose a different name."
            continue
        fi

        break
    done

    while true; do
        read -p "Number of columns: " cols
        if [[ "$cols" =~ ^[1-9][0-9]*$ ]]; then
            break
        else
            echo " Invalid input. Please enter a positive integer."
        fi
    done
    colnames=(); coltypes=(); colconds=()

    for ((i=1; i<=cols; i++)); do
        while true; do
            read -p "Col $i name: " colname
            cname=$(user_input "$colname")

            if [[ "$cname" == "invalid" ]]; then
                echo "Invalid column name. Try again."
                continue
            fi


            if [[ " ${colnames[*]} " =~ " $cname " ]]; then
                echo "Column '$cname' already exists. Choose a different name."
                continue
            fi

            break
        done

       while true; do
            read -p "Type (int/string): " coltype
           coltype="${coltype,,}"  
        if [[ "$coltype" == "int" || "$coltype" == "string" ]]; then
                break
            else
                echo " Invalid type. Please enter 'int' or 'string'."
            fi
        done
        while true; do
            read -p "Constraint (pk/none): " colcon
            colcon=$(echo "$colcon" | tr '[:upper:]' '[:lower:]')
            if [[ "$colcon" =~ ^(pk|none)$ ]]; then
                break
            else
                echo " Invalid constraint. Please enter 'pk' or 'none'."
            fi
        done

        colnames+=("$cname")
        coltypes+=("$coltype")
        colconds+=("$colcon")
    done

    echo "${colnames[*]}" > "$tname"
    echo "${coltypes[*]}" >> "$tname"
    echo "${colconds[*]}" >> "$tname"
    echo " Table '$tname' created successfully."
}

row_menu() {
    tname=$1
    while true; do
        select choice in "Insert" "Select" "Delete" "Update" "Back"; do
            case $REPLY in
                1)
                    insert_row "$tname"
                    break
                    ;;
                2)
                    select_data "$tname"
                    break
                    ;;
                3)
                    delete_data "$tname"
                    break
                    ;;
                4)
                    update_data "$tname"
                    break
                    ;;
                5)
                    export PS3="DB [$(basename "$PWD")] >> "
                    return
                    ;;
                *)
                    echo "Invalid choice."
                    break
                    ;;
            esac
        done
    done
}

insert_row() {
    IFS= read -r line1 < "$1"
    IFS= read -r line2 < <(tail -n +2 "$1" | head -n 1)
    IFS= read -r line3 < <(tail -n +3 "$1" | head -n 1)

    IFS=' ' read -r -a names <<< "$line1"
    IFS=' ' read -r -a types <<< "$line2"
    IFS=' ' read -r -a conds <<< "$line3"

    row=()

    for i in "${!names[@]}"; do
        while true; do
            read -p "${names[i]} (${types[i]}): " val

            if ! validate_type "$val" "${types[i]}"; then
                echo " Type mismatch. Expected ${types[i]}."
                continue
            fi

            if [[ "${conds[i]}" == "pk" ]]; then
                if awk -v idx=$((i+1)) -v v="$val" 'NR>3 && $idx==v' "$1" | grep -q .; then
                    echo " PK must be unique. Value '$val' already exists."
                    continue
                fi
            fi

            break
        done
        row+=("$val")
    done

    echo "${row[*]}" >> "$1"
    echo "Row inserted successfully."
}

select_data() {
    echo "1) All rows  2) Column  3) Where condition"
    read -p "Choice: " opt

    case "$opt" in
        1)
            awk 'NR==1{split($0,cols)} NR>3{
                for(i=1;i<=NF;i++) printf "%-15s", $i
                print ""
            }' "$1"
            ;;

        2)
            read -p "Column name: " cname
            idx=$(head -1 "$1" | tr ' ' '\n' | grep -n "^$cname$" | cut -d: -f1)

            if [[ "$idx" ]]; then
                awk -v i="$idx" 'NR>3 {print $i}' "$1"
            else
                echo "Column not found."
            fi
            ;;

        3)
            read -p "Condition (col=val): " cond
            key=${cond%%=*}
            val=${cond##*=}
            idx=$(head -1 "$1" | tr ' ' '\n' | grep -n "^$key$" | cut -d: -f1)

            if [[ "$idx" ]]; then
                awk -v i="$idx" -v v="$val" 'NR>3 && $i==v {
                    for(j=1;j<=NF;j++) printf "%-15s", $j
                    print ""
                }' "$1"
            else
                echo "Column not found."
            fi
            ;;
        *)
            echo "Invalid option."
            ;;
    esac
}

delete_data() {
    echo "1) By condition  2) All rows"
    read -p "Choice: " opt

    case "$opt" in
        1)
            read -p "Condition (column=value): " cond

            if [[ "$cond" != *=* ]]; then
                echo "Invalid format. Use column=value."
                return
            fi

            key=${cond%%=*}
            val=${cond##*=}

            idx=$(head -1 "$1" | tr ' ' '\n' | grep -n "^$key$" | cut -d: -f1)

            if [[ -z "$idx" ]]; then
                echo "Column '$key' not found."
                return
            fi


            awk -v i="$idx" -v v="$val" 'NR<=3 || $i!=v' "$1" > tmp && mv tmp "$1"
            echo "Rows where $key=$val deleted."
            ;;

        2)

            head -n 3 "$1" > tmp && mv tmp "$1"
            echo "All rows deleted. Metadata preserved."
            ;;

        *)
            echo "Invalid option."
            ;;
    esac
}

update_data() {
    read -p "Condition (column=value): " cond

    if [[ "$cond" != *=* ]]; then
        echo "Invalid format. Use column=value."
        return
    fi

    key=${cond%%=*}
    val=${cond##*=}

    read -p "Column to update: " col
    read -p "New value: " newval
    Kcol=$(head -1 "$1" | tr ' ' '\n' | grep -n "^$key$" | cut -d: -f1)
    ucol=$(head -1 "$1" | tr ' ' '\n' | grep -n "^$col$" | cut -d: -f1)

    if [[ -z "$Kcol" || -z "$ucol" ]]; then
        echo "Column not found."
        return
    fi

    coltype=$(sed -n '2p' "$1" | cut -d' ' -f"$ucol")

    if ! validate_type "$newval" "$coltype"; then
        echo "Type mismatch. Expected $coltype."
        return
    fi

    awk -v i="$Kcol" -v v="$val" -v u="$ucol" -v nv="$newval" '
        NR<=3 {print; next}
        {
            if ($i == v) $u = nv
            print
        }
    ' "$1" > tmp && mv tmp "$1"

    echo "Rows where $key=$val updated: $col → $newval"
}

db_menu
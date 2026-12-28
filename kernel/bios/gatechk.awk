# DosCodeEntry exports both the routine and its vector. LINK lists symbols
# twice, can vary their case and limits public names to 31 characters.
FILENAME == ARGV[1] {
    if ($1 ~ /^0000:[0-9A-Fa-f]+$/ && NF == 2) {
        sub(/\r$/, "", $2)
        address[toupper($2)] = toupper(substr($1, 6))
    }
    next
}

# FCBPACK emits (vector address, body offset) pairs followed by FFFFh.
$1 == "DW" {
    gsub(/,/, " ")
    for (i = 2; i <= NF; i++) {
        if (++words % 2 && $i != 65535)
            registered[sprintf("%04X", $i)]++
    }
}

END {
    for (name in address) {
        vector = substr(name "_VECTOR", 1, 31)
        if (vector == name || !(vector in address))
            continue
        at = address[vector]
        if (registered[at] != 1) {
            print ARGV[1] ": " name " at " at " has " (registered[at] + 0) " registrations in " ARGV[2]
            bad = 1
        }
        delete registered[at]
    }
    for (at in registered) {
        print ARGV[2] ": undeclared DOS gateway vector at " at
        bad = 1
    }
    exit bad
}

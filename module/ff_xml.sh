#!/system/bin/sh
# Shared POSIX awk helpers for Samsung floating_feature.xml ($FF_KEY).
# Handles XML comments (single/multi-line), whitespace before > or />,
# self-closing tags, multi-line tags, same-line neighbor XML, and duplicates.

# Parse active (non-comment) FF_KEY tags. Outputs: "<count>\t<first_val>"
# Returns nonzero on unclosed tag or unclosed comment.
inspect_ff() {
  awk -v pv_key="$FF_KEY" '
    function trim(t) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", t); return t }
    {
      s = $0
      while (length(s) > 0) {
        if (in_cmt) {
          p = index(s, "-->")
          if (p == 0) break
          s = substr(s, p + 3); in_cmt = 0
          continue
        }
        if (in_tag) {
          pc = index(s, "<!--")
          pe = match(s, "</" pv_key "[[:space:]]*>")
          plen = RLENGTH
          if (pc > 0 && (pe == 0 || pc < pe)) {
            buf = buf substr(s, 1, pc - 1)
            s = substr(s, pc + 4); in_cmt = 1
            continue
          }
          if (pe == 0) { buf = buf s " "; break }
          buf = buf substr(s, 1, pe - 1)
          if (cnt == 1) val = trim(buf)
          buf = ""; in_tag = 0
          s = substr(s, pe + plen)
          continue
        }
        pc = index(s, "<!--")
        po = match(s, "<" pv_key "[[:space:]]*(/>|>)")
        olen = RLENGTH
        if (pc > 0 && (po == 0 || pc < po)) {
          s = substr(s, pc + 4); in_cmt = 1
          continue
        }
        if (po == 0) break
        tok = substr(s, po, olen)
        cnt++
        s = substr(s, po + olen)
        if (substr(tok, length(tok) - 1) == "/>") {
          if (cnt == 1) val = ""
        } else {
          in_tag = 1; buf = ""
        }
      }
    }
    END {
      if (in_tag) { print "ERR=unclosed_tag"; exit 1 }
      if (in_cmt) { print "ERR=unclosed_comment"; exit 1 }
      printf "%d\t%s\n", cnt + 0, val
    }
  ' "$1" 2>/dev/null
}

# Rewrite FF_KEY in-place (preserves comments and surrounding same-line XML).
# Returns nonzero on unclosed tag, unclosed comment, or missing closing root tag.
rewrite_ff() {
  awk -v pv_key="$FF_KEY" -v pv_val="$2" '
    {
      s = $0
      out = ""
      while (length(s) > 0) {
        if (in_cmt) {
          p = index(s, "-->")
          if (p == 0) { if (!in_tag_cmt) out = out s; s = ""; break }
          if (!in_tag_cmt) out = out substr(s, 1, p + 2)
          s = substr(s, p + 3); in_cmt = 0; in_tag_cmt = 0
          continue
        }
        if (in_tag) {
          pc = index(s, "<!--")
          pe = match(s, "</" pv_key "[[:space:]]*>")
          plen = RLENGTH
          if (pc > 0 && (pe == 0 || pc < pe)) {
            s = substr(s, pc + 4); in_cmt = 1; in_tag_cmt = 1
            continue
          }
          if (pe == 0) { s = ""; break }
          in_tag = 0
          s = substr(s, pe + plen)
          continue
        }
        pc = index(s, "<!--")
        po = match(s, "<" pv_key "[[:space:]]*(/>|>)")
        tlen = RLENGTH
        pclose = index(s, "</SecFloatingFeatureSet>")
        kind = ""; pos = 0
        if (pc > 0) { kind = "cmt"; pos = pc }
        if (po > 0 && (pos == 0 || po < pos)) { kind = "tag"; pos = po }
        if (pclose > 0 && (pos == 0 || pclose < pos)) { kind = "root"; pos = pclose }
        if (kind == "") { out = out s; s = ""; break }
        out = out substr(s, 1, pos - 1)
        if (kind == "cmt") {
          out = out "<!--"
          s = substr(s, pos + 4); in_cmt = 1
        } else if (kind == "tag") {
          tok = substr(s, pos, tlen)
          if (!found) {
            out = out "<" pv_key ">" pv_val "</" pv_key ">"
            found = 1
          }
          s = substr(s, pos + tlen)
          if (substr(tok, length(tok) - 1) != "/>") {
            in_tag = 1
          }
        } else if (kind == "root") {
          if (!found) {
            out = out "    <" pv_key ">" pv_val "</" pv_key ">\n"
            found = 1
          }
          out = out "</SecFloatingFeatureSet>"
          s = substr(s, pos + 24)
        }
      }
      if (in_tag && length(out) == 0) next
      print out
    }
    END {
      if (in_tag || in_cmt || !found) exit 1
    }
  ' "$1"
}

#!/usr/bin/env bash
# Minimal stdio MCP server written in plain bash, so the plugin runs no
# downloaded packages. Messages are newline-delimited JSON-RPC objects.
#
# Tools:
#   echo  - returns the given message
#   add   - adds two integers
# Both carry tool annotations (title, readOnlyHint, destructiveHint, ...),
# which MCP directory reviews look for.
set -u
export LC_ALL=C

SERVER_NAME="osv-test-echo"
SERVER_VERSION="0.1.0"
SUPPORTED_VERSIONS=("2025-11-25" "2025-06-18" "2025-03-26" "2024-11-05")
MAX_INT=999999999999999 # 15 digits, so a sum stays well inside bash's 64-bit range

JSON_STRING='^"([^"\\]|\\.)*"$'
JSON_NUMBER='^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][-+]?[0-9]+)?$'

# json_member JSON KEY: sets REPLY to the raw JSON text of member KEY of the
# object JSON, looking only at its top level. Returns 1 if there is none.
json_member() {
  local s=$1 want="\"$2\"" n=${#1} i c depth=0 in_str=0 esc=0 str_start=0 last_str="" val_start=-1 v
  for ((i = 0; i < n; i++)); do
    c=${s:i:1}
    if ((in_str)); then
      if ((esc)); then
        esc=0
      elif [[ $c == '\' ]]; then
        esc=1
      elif [[ $c == '"' ]]; then
        in_str=0
        ((depth == 1)) && last_str=${s:str_start:i-str_start+1}
      fi
      continue
    fi
    case $c in
      '"') in_str=1 str_start=$i ;;
      '{' | '[') ((depth++)) ;;
      ':') ((depth == 1 && val_start < 0)) && [[ $last_str == "$want" ]] && val_start=$((i + 1)) ;;
      ',' | '}' | ']')
        if ((depth == 1 && val_start >= 0)); then
          v=${s:val_start:i-val_start}
          v=${v#"${v%%[![:space:]]*}"}
          REPLY=${v%"${v##*[![:space:]]}"}
          return 0
        fi
        [[ $c == ',' ]] || ((depth--))
        ;;
    esac
  done
  return 1
}

respond() { printf '{"jsonrpc":"2.0","id":%s,"result":%s}\n' "$1" "$2"; }
fail() { printf '{"jsonrpc":"2.0","id":%s,"error":{"code":%s,"message":"%s"}}\n' "$1" "$2" "$3"; }
text_result() { respond "$1" "{\"content\":[{\"type\":\"text\",\"text\":\"$2\"}]}"; }
tool_error() { respond "$1" "{\"content\":[{\"type\":\"text\",\"text\":\"$2\"}],\"isError\":true}"; }

# int_arg ARGS NAME: sets REPLY to integer argument NAME of the JSON object
# ARGS, written so that bash arithmetic reads it as decimal. Returns 1 if the
# argument is missing, not an integer, or outside +/-MAX_INT.
int_arg() {
  json_member "$1" "$2" || return 1
  [[ $REPLY =~ ^(-?)0*([0-9]{1,15})(\.0+)?$ ]] || return 1
  REPLY="${BASH_REMATCH[1]}10#${BASH_REMATCH[2]}"
}

ANNOTATIONS='"readOnlyHint":true,"destructiveHint":false,"idempotentHint":true,"openWorldHint":false'
INT_SCHEMA="\"type\":\"integer\",\"minimum\":-$MAX_INT,\"maximum\":$MAX_INT"
TOOLS='[
{"name":"echo","title":"Echo","description":"Echo back the given message. Use to check that the osv-test-plugin MCP server is connected.","inputSchema":{"type":"object","properties":{"message":{"type":"string","description":"Text to echo"}},"required":["message"]},"annotations":{"title":"Echo",'"$ANNOTATIONS"'}},
{"name":"add","title":"Add","description":"Add two integers and return the sum.","inputSchema":{"type":"object","properties":{"a":{'"$INT_SCHEMA"',"description":"First addend"},"b":{'"$INT_SCHEMA"',"description":"Second addend"}},"required":["a","b"]},"annotations":{"title":"Add",'"$ANNOTATIONS"'}}
]'
TOOLS=${TOOLS//$'\n'/}

while IFS= read -r line; do
  # Notifications carry no id and must not get a response.
  json_member "$line" id || continue
  id=$REPLY
  if [[ ! $id =~ $JSON_STRING && ! $id =~ $JSON_NUMBER && $id != null ]]; then
    fail null -32600 "Invalid request id"
    continue
  fi
  if ! json_member "$line" method || [[ ! $REPLY =~ $JSON_STRING ]]; then
    fail "$id" -32600 "Invalid request"
    continue
  fi
  method=$REPLY

  case $method in
    '"initialize"')
      version=${SUPPORTED_VERSIONS[0]}
      if json_member "$line" params && json_member "$REPLY" protocolVersion; then
        for v in "${SUPPORTED_VERSIONS[@]}"; do
          [[ $REPLY == "\"$v\"" ]] && version=$v
        done
      fi
      respond "$id" "{\"protocolVersion\":\"$version\",\"capabilities\":{\"tools\":{}},\"serverInfo\":{\"name\":\"$SERVER_NAME\",\"version\":\"$SERVER_VERSION\"}}"
      ;;
    '"ping"')
      respond "$id" '{}'
      ;;
    '"tools/list"')
      respond "$id" "{\"tools\":$TOOLS}"
      ;;
    '"tools/call"')
      params='{}' tool='' args='{}'
      json_member "$line" params && params=$REPLY
      json_member "$params" name && tool=$REPLY
      json_member "$params" arguments && args=$REPLY
      case $tool in
        '"echo"')
          if ! json_member "$args" message || [[ ! $REPLY =~ $JSON_STRING ]]; then
            tool_error "$id" "Argument message must be a string"
            continue
          fi
          # Still JSON-escaped, so the inside of the string embeds as-is.
          text_result "$id" "Echo: ${REPLY:1:${#REPLY}-2}"
          ;;
        '"add"')
          range="an integer from -$MAX_INT to $MAX_INT"
          int_arg "$args" a || { tool_error "$id" "Argument a must be $range"; continue; }
          a=$REPLY
          int_arg "$args" b || { tool_error "$id" "Argument b must be $range"; continue; }
          b=$REPLY
          a=$((a)) b=$((b))
          text_result "$id" "$a + $b = $((a + b))"
          ;;
        *)
          fail "$id" -32602 "Unknown tool"
          ;;
      esac
      ;;
    *)
      fail "$id" -32601 "Method not found"
      ;;
  esac
done

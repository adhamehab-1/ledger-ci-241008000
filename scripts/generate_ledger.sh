#!/usr/bin/env bash

target_dir="${1:-batches}"
maintainer_id="241008000"
high_value_limit=500

if [ ! -d "$target_dir" ]; then
  echo "Error: folder '$target_dir' not found" >&2
  exit 1
fi

has_csv=0
for f in "$target_dir"/*.csv; do
  if [ -f "$f" ]; then
    has_csv=1
    break
  fi
done

if [ "$has_csv" -eq 0 ]; then
  echo "Error: no csv files in '$target_dir'" >&2
  exit 1
fi

total_tx=0
approved_volume=0
total_issues=0
high_value_tx=0

elec_tx=0
elec_app=0
elec_iss=0

food_tx=0
food_app=0
food_iss=0

travel_tx=0
travel_app=0
travel_iss=0

soft_tx=0
soft_app=0
soft_iss=0

for file in "$target_dir"/*.csv; do
  while IFS=, read -r tx_id category status amount; do
    [ -z "$tx_id" ] && continue

    total_tx=$((total_tx + 1))

    if [ "$status" = "APPROVED" ]; then
      approved_volume=$((approved_volume + amount))
    elif [ "$status" = "FLAGGED" ] || [ "$status" = "DECLINED" ]; then
      total_issues=$((total_issues + 1))
    fi

    if [ "$amount" -gt "$high_value_limit" ]; then
      high_value_tx=$((high_value_tx + 1))
    fi

    if [ "$category" = "electronics" ]; then
      elec_tx=$((elec_tx + 1))
      [ "$status" = "APPROVED" ] && elec_app=$((elec_app + amount))
      ([ "$status" = "FLAGGED" ] || [ "$status" = "DECLINED" ]) && elec_iss=$((elec_iss + 1))
    elif [ "$category" = "food" ]; then
      food_tx=$((food_tx + 1))
      [ "$status" = "APPROVED" ] && food_app=$((food_app + amount))
      ([ "$status" = "FLAGGED" ] || [ "$status" = "DECLINED" ]) && food_iss=$((food_iss + 1))
    elif [ "$category" = "travel" ]; then
      travel_tx=$((travel_tx + 1))
      [ "$status" = "APPROVED" ] && travel_app=$((travel_app + amount))
      ([ "$status" = "FLAGGED" ] || [ "$status" = "DECLINED" ]) && travel_iss=$((travel_iss + 1))
    elif [ "$category" = "software" ]; then
      soft_tx=$((soft_tx + 1))
      [ "$status" = "APPROVED" ] && soft_app=$((soft_app + amount))
      ([ "$status" = "FLAGGED" ] || [ "$status" = "DECLINED" ]) && soft_iss=$((soft_iss + 1))
    fi
  done < "$file"
done

elec_tag="[CLEAR]"
[ "$elec_iss" -gt 0 ] && elec_tag="[REVIEW]"

food_tag="[CLEAR]"
[ "$food_iss" -gt 0 ] && food_tag="[REVIEW]"

travel_tag="[CLEAR]"
[ "$travel_iss" -gt 0 ] && travel_tag="[REVIEW]"

soft_tag="[CLEAR]"
[ "$soft_iss" -gt 0 ] && soft_tag="[REVIEW]"

echo "# Payment Ledger Audit Report"
echo "-Maintainer ID: $maintainer_id"
echo "-Total Transactions: $total_tx"
echo "-Approved Volume: \$$approved_volume"
echo "-Flagged or Declined: $total_issues"
echo "-High-Value Transactions (>$high_value_limit): $high_value_tx"
echo ""
echo "## Breakdown by Category"
echo "-electronics: $elec_tx transactions (\$$elec_app approved, $elec_iss issues) $elec_tag"
echo "-food: $food_tx transactions (\$$food_app approved, $food_iss issues) $food_tag"
echo "-travel: $travel_tx transactions (\$$travel_app approved, $travel_iss issues) $travel_tag"
if [ "$soft_tx" -gt 0 ]; then
  echo "-software: $soft_tx transactions (\$$soft_app approved, $soft_iss issues) $soft_tag"
fi

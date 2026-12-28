# Bring back the graphics card when it missed PCIe link training at power-on: retrain
# the link and rescan the bus. Runs before the greeter, or by hand over SSH.
#
# The card is matched by vendor and device. When it is absent the bus numbers shift, and
# its usual address belongs to something else.
gpu_id="1002:7551"       # Radeon AI PRO R9700
root_port="0000:00:01.0" # The processor's x16 port, which the card is in
attempts=3

log() { echo "$1" >&2; }
gpu_present() { [[ -n "$(lspci -n -d "$gpu_id")" ]]; }

if gpu_present; then
  log "$gpu_id is present"
  exit 0
fi

log "$gpu_id is not on the PCI bus: retraining $root_port"
for ((i = 1; i <= attempts; i++)); do
  # Bit 5 of the Link Control register is Retrain Link. The mask leaves the rest alone.
  setpci -s "$root_port" CAP_EXP+0x10.w=0x20:0x20 || log "could not write to $root_port"
  sleep 3
  echo 1 >/sys/bus/pci/rescan
  sleep 2
  if gpu_present; then
    log "recovered on attempt $i"
    # The rescan loads the driver. Give it a moment before the greeter looks for a screen.
    sleep 3
    exit 0
  fi
done

log "still absent after $attempts attempts: turn the power off and on again"
exit 1

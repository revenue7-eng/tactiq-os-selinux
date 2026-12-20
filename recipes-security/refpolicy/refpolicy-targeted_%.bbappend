FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

TACTIQ_MODULES = "tactiq_fixes tactiq_agent tactiq_tpm tactiq_verifier tactiq_tamper tactiq_vault tactiq_ctl tactiq_rauc agentgateway tactiq_edge_daemon tactiq_ima tactiq_log tactiq_netperm tactiq_stop tactiq_reftool tactiq_plant tactiq_anchor"

SRC_URI += " \
    file://0001-squashfs-genfscon-tactiq.patch \
    file://0001-corenetwork-declare-agentgateway-port.patch \
    file://0004-corenetwork-declare-tactiq-stop-port.patch \
    file://0005-corenetwork-declare-agentgateway-mgmt-ports.patch \
    file://0003-udev-own-type-for-udev-tmpfs-files-backport.patch \
    file://0006-init-daemons-never-use-ttys.patch \
    file://0007-corenetwork-declare-modbus-port.patch \
\
    file://tactiq_fixes.te \
    file://tactiq_fixes.fc \
    file://tactiq_fixes.if \
    file://tactiq_agent.te \
    file://tactiq_agent.fc \
    file://tactiq_agent.if \
    file://tactiq_tpm.te \
    file://tactiq_tpm.fc \
    file://tactiq_tpm.if \
    file://tactiq_verifier.te \
    file://tactiq_verifier.fc \
    file://tactiq_verifier.if \
    file://tactiq_tamper.te \
    file://tactiq_tamper.fc \
    file://tactiq_tamper.if \
    file://tactiq_vault.te \
    file://tactiq_vault.fc \
    file://tactiq_vault.if \
    file://tactiq_ctl.te \
    file://tactiq_ctl.fc \
    file://tactiq_ctl.if \
    file://tactiq_rauc.te \
    file://tactiq_rauc.fc \
    file://tactiq_rauc.if \
    file://agentgateway.te \
    file://agentgateway.fc \
    file://agentgateway.if \
    file://tactiq_edge_daemon.te \
    file://tactiq_edge_daemon.fc \
    file://tactiq_edge_daemon.if \
    file://tactiq_ima.te \
    file://tactiq_ima.fc \
    file://tactiq_ima.if \
    file://tactiq_log.te \
    file://tactiq_log.fc \
    file://tactiq_log.if \
    file://tactiq_netperm.te \
    file://tactiq_netperm.fc \
    file://tactiq_netperm.if \
    file://tactiq_stop.te \
    file://tactiq_stop.fc \
    file://tactiq_stop.if \
    file://tactiq_reftool.te \
    file://tactiq_reftool.fc \
    file://tactiq_reftool.if \
    file://tactiq_plant.te \
    file://tactiq_plant.fc \
    file://tactiq_plant.if \
    file://tactiq_anchor.te \
    file://tactiq_anchor.fc \
    file://tactiq_anchor.if \
"

do_compile:prepend() {
    for mod in ${TACTIQ_MODULES}; do
        if [ -f ${UNPACKDIR}/${mod}.te ]; then
            cp ${UNPACKDIR}/${mod}.te ${S}/policy/modules/services/
            cp ${UNPACKDIR}/${mod}.fc ${S}/policy/modules/services/
            cp ${UNPACKDIR}/${mod}.if ${S}/policy/modules/services/
            echo "${mod} = module" >> ${S}/policy/modules.conf
            bbnote "Injected TactiQ SELinux module: ${mod}"
        fi
    done
}

# --- Dev-policy overlay (measurement channel) ---
# Injected only under the tactiq-dev-policy override (set in dev local.conf).
# Prod builds omit the override -> these modules never enter the policy.
TACTIQ_MODULES:append:tactiq-dev-policy = " tactiq_measurement"

SRC_URI:append:tactiq-dev-policy = " \
    file://tactiq_measurement.te \
    file://tactiq_measurement.fc \
    file://tactiq_measurement.if \
"

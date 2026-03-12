#!/bin/bash

# Bulk import script - iterates over all json files in network/data and
# invokes corresponding chaincode functions via the CLI container.
# Requires the Fabric network to be running and chaincode deployed.

set -e

DATA_DIR="$(pwd)/data"
CHANNEL=healthcare-channel
CC=medtwin

# helper to invoke chaincode with JSON array of args
invoke() {
    local func=$1
    shift
    local args=$@
    docker exec $HOSPITAL_ENV cli peer chaincode invoke \
        $ORDERER_ARGS -C $CHANNEL -n $CC \
        -c '{"function":"'$func'","Args":['"$args"']}' --waitForEvent
}

# Patients
if [ -f "$DATA_DIR/patients.json" ]; then
    echo "Importing patients..."
    jq -c '.[]' "$DATA_DIR/patients.json" | while read -r pat; do
        id=$(jq -r '.patientID' <<<"$pat")
        name=$(jq -r '.name' <<<"$pat")
        dob=$(jq -r '.dateOfBirth' <<<"$pat")
        gender=$(jq -r '.gender' <<<"$pat")
        phone=$(jq -r '.phone' <<<"$pat")
        email=$(jq -r '.email' <<<"$pat")
        hosp=$(jq -r '.registeredBy' <<<"$pat")
        invoke RegisterPatient \
            '"'$id'"' '"'$name'"' '"'$dob'"' '"'$gender'"' '"'$phone'"' '"'$email'"' '"'$hosp'"'
    done
fi

# Medical records
if [ -f "$DATA_DIR/records.json" ]; then
    echo "Importing medical records..."
    jq -c '.[]' "$DATA_DIR/records.json" | while read -r rec; do
        rid=$(jq -r '.recordID' <<<"$rec")
        pid=$(jq -r '.patientID' <<<"$rec")
        did=$(jq -r '.doctorID' <<<"$rec")
        hid=$(jq -r '.hospitalID' <<<"$rec")
        rtype=$(jq -r '.recordType' <<<"$rec")
        diag=$(jq -r '.diagnosis' <<<"$rec")
        plan=$(jq -r '.treatmentPlan' <<<"$rec")
        labs=$(jq -r '.labResults' <<<"$rec")
        img=$(jq -r '.imagingHash' <<<"$rec")
        pres=$(jq -r '.prescription' <<<"$rec")
        invoke CreateMedicalRecord \
            '"'$rid'"' '"'$pid'"' '"'$did'"' '"'$hid'"' '"'$rtype'"' '"'$diag'"' '"'$plan'"' '"'$labs'"' '"'$img'"' '"'$pres'"'
    done
fi

# Claims
if [ -f "$DATA_DIR/claims.json" ]; then
    echo "Importing insurance claims..."
    jq -c '.[]' "$DATA_DIR/claims.json" | while read -r clm; do
        cid=$(jq -r '.claimID' <<<"$clm")
        pid=$(jq -r '.patientID' <<<"$clm")
        sub=$(jq -r '.submittedBy' <<<"$clm")
        recs=$(jq -c '.recordIDs' <<<"$clm")
        amt=$(jq -r '.claimAmount' <<<"$clm")
        invoke SubmitClaim \
            '"'$cid'"' '"'$pid'"' '"'$sub'"' '"'$recs'"' '"'$amt'"'
    done
fi

# Twins
if [ -f "$DATA_DIR/twins.json" ]; then
    echo "Importing digital twins..."
    jq -c '.[]' "$DATA_DIR/twins.json" | while read -r twn; do
        tid=$(jq -r '.twinID' <<<"$twn")
        pid=$(jq -r '.patientID' <<<"$twn")
        mv=$(jq -r '.modelVersion' <<<"$twn")
        shash=$(jq -r '.simulationHash' <<<"$twn")
        ai=$(jq -r '.aiMetadata' <<<"$twn")
        upd=$(jq -r '.updatedBy' <<<"$twn")
        rp=$(jq -c '.riskPredictions' <<<"$twn")
        invoke CreateDigitalTwin \
            '"'$tid'"' '"'$pid'"' '"'$mv'"' '"'$shash'"' '"'$ai'"' '"'$upd'"' '"'$rp'"'
    done
fi

echo "Import script completed."

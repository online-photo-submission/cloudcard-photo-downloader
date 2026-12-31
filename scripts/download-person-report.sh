#!/bin/bash

curlUrl="https://api.onlinephotosubmission.com"
persistentAccessToken=""
outputDir=""
photoDir=""
batchSize=500

shopt -s nullglob

response=$(curl --location ${curlUrl}/authentication-token --header 'Content-Type: application/json' --data '{"persistentAccessToken": "'$persistentAccessToken'"}')

authToken=$(echo $response | grep -o '"tokenValue":"[^"]*' | sed 's/"tokenValue":"//')
DateTime=$(date '+%Y-%m-%d_%H-%M-%S')

for f in "$photoDir"/*.jpg
do
    echo "${f##*/}" | cut -f 1 -d '.' >> quotesVar.temp
done

outputFile="$outputDir/downloaded-photo-info_$DateTime.csv"
rm -f "$outputFile"

if [ -s quotesVar.temp ]; then
    # Split the photo IDs into batches of $batchSize so each request body stays under the WAF's 8 KB limit
    split -l $batchSize quotesVar.temp idBatch_

    firstBatch=true
    for batch in idBatch_*
    do
        commaVar=$(paste -sd, - < "$batch")
        echo "{ \"include\": [$commaVar] }" > request-body.json

        curl --location --request POST "${curlUrl}/api/reports/people" \
         --header "X-Auth-Token: $authToken" \
         --header "Accept: text/csv" \
         --header "Content-Type: application/json" \
         --data "@request-body.json" \
         --output batchResponse.csv

        if [ "$firstBatch" = true ]; then
            cat batchResponse.csv > "$outputFile"
            firstBatch=false
        else
            # skip the header row on every batch after the first
            tail -n +2 batchResponse.csv >> "$outputFile"
        fi

        rm -f "$batch" request-body.json batchResponse.csv
    done
fi

rm -f quotesVar.temp
# rm "$photoDir/*.jpg"

curl --location ${curlUrl}/person/me/logout --header 'X-Auth-Token: '$authToken'' --header 'Accept: application/json' --header 'Content-Type: application/json' --data '{"authenticationToken": "'$authToken'"}'

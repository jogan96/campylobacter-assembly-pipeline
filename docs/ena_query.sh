#!/usr/bin/env bash
# Query used to select test accessions from the ENA.
# tax_eq(197) is Campylobacter jejuni.

curl -s "https://www.ebi.ac.uk/ena/portal/api/search?result=read_run&query=tax_eq(197)%20AND%20library_layout=%22PAIRED%22%20AND%20instrument_platform=%22ILLUMINA%22%20AND%20library_source=%22GENOMIC%22&fields=run_accession,read_count,fastq_ftp&format=tsv&limit=200"

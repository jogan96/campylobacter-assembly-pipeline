# Campylobacter assembly and annotation pipeline

[![Test pipeline](https://github.com/jogan96/campylobacter-assembly-pipeline/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/jogan96/campylobacter-assembly-pipeline/actions/workflows/test.yml)

A reproducible Snakemake workflow that takes *Campylobacter jejuni* short-read accessions from the European Nucleotide Archive and returns quality-controlled, annotated draft genome assemblies with a combined QC report. Every stage runs in a pinned conda environment, and the whole pipeline is executed on a clean machine on every push.

![Pipeline DAG](docs/dag.svg)

## Quickstart

    git clone https://github.com/jogan96/campylobacter-assembly-pipeline.git
    cd campylobacter-assembly-pipeline
    conda create -n snakemake -c conda-forge -c bioconda snakemake=9 pandas -y
    conda activate snakemake
    snakemake --snakefile workflow/Snakefile --use-conda --cores 4

No data download is needed beforehand. The pipeline fetches its own reads from the ENA.

## What it does

| Stage | Tool | Purpose |
|---|---|---|
| Fetch | wget | Downloads paired FASTQ files from the ENA by URL |
| Subsample | seqtk | Reduces each sample to a fixed read depth |
| Raw QC | FastQC | Per-base quality, adapter content, duplication |
| Trim | fastp | Adapter removal and length filtering |
| Assemble | SPAdes | De novo assembly in isolate mode |
| Assess | QUAST | Contiguity and assembly statistics |
| Annotate | Prokka | Gene prediction and functional annotation |
| Report | MultiQC | Combines all per-sample metrics into one HTML report |

## Inputs

`config/samples.tsv`, a tab-separated file with one row per sample:

    sample       fq1_url                        fq2_url
    DRR378445    https://...DRR378445_1.fastq.gz  https://...DRR378445_2.fastq.gz

URLs are stored explicitly rather than derived from the accession. The ENA path layout is not consistent across accession formats, some runs sit under an extra numbered subdirectory, so constructing paths programmatically breaks on other datasets.

## Profiles

| Profile | Config | Samples | Pairs | Approx. coverage | Purpose |
|---|---|---|---|---|---|
| Full | `config/config.yaml` | 3 | 400,000 | 37x | Production run |
| Test | `config/config_test.yaml` | 1 | 150,000 | 14x | CI smoke test |

Run the test profile with:

    snakemake --snakefile workflow/Snakefile --configfile config/config_test.yaml --use-conda --cores 2

## Outputs

    results/
      trimmed/              Adapter-trimmed reads
      assembly/<sample>/    SPAdes output including contigs.fasta
      quast/<sample>/       Assembly statistics
      annotation/<sample>/  Prokka GFF, FAA, GBK and summary counts
      qc/
        fastqc/             Per-sample raw read QC
        fastp/              Trimming reports
        multiqc_report.html Combined report
    logs/                   One log per rule per sample

## Results

Three *C. jejuni* isolates at approximately 37-fold coverage, contigs filtered at 500 bp:

| Sample | Contigs | Total length | N50 | L50 | GC |
|---|---|---|---|---|---|
| DRR378445 | 30 | 1,606,355 | 185,000 | 4 | 30.52% |
| DRR378452 | 23 | 1,681,577 | 160,930 | 5 | 30.47% |
| DRR378465 | 35 | 1,706,539 | 140,106 | 5 | 30.27% |

GC content of 30.3 to 30.5% is consistent with *C. jejuni* and serves as a first check against contamination. Total lengths fall within the expected 1.6 to 1.7 Mb range. An L50 of 4 to 5 means fewer than six contigs span half of each genome.

Annotation of the same three assemblies with Prokka:

| Sample | CDS | tRNA | rRNA | tmRNA |
|---|---|---|---|---|
| DRR378445 | 1,605 | 33 | 2 | 1 |
| DRR378452 | 1,724 | 33 | 3 | 1 |
| DRR378465 | 1,745 | 38 | 3 | 1 |

CDS counts of 1,605 to 1,745 are consistent with published *C. jejuni* genomes. The low rRNA counts are expected rather than a failure. *C. jejuni* carries three rRNA operons which are near-identical repeats, and short-read assemblers collapse them into a single copy once coverage is sufficient to join the flanking sequence. A more fragmented assembly of the same organism leaves those copies on separate contigs and therefore reports more rRNA genes while being a worse assembly overall.

## Parameter decisions

Every value below is a deliberate choice rather than a default.

**Subsampling to 400,000 read pairs.** Reads in this dataset are 75 bp and already quality-trimmed, so 400,000 pairs gives roughly 60 Mb of sequence against a 1.64 Mb genome, or about 37-fold coverage. That is comfortably above the point where SPAdes resolves repeats well, without the runtime cost of the full 87-fold depth available.

**Identical seqtk seed on both mates.** `-s100` is applied to the forward and reverse files separately. Using the same seed is what keeps read pairs matched. A different seed on each mate would silently break pairing and degrade the assembly without producing any error.

**fastp minimum length of 36 bp, not 50.** Reads here are only 75 bp and have been trimmed already, so a 50 bp floor would discard a substantial fraction of usable sequence. For untrimmed 150 bp data a higher floor would be appropriate.

**SPAdes `--isolate` mode.** These are clonal bacterial isolates at high coverage, which is exactly the case this mode is designed for. It skips the BayesHammer error-correction pass, which is the slowest stage, and is not appropriate for low-coverage or metagenomic data.

**SPAdes memory capped at 8 GB.** The default limit is 250 GB, which exceeds what WSL2 and most CI runners provide, and SPAdes aborts rather than adapting. Capping it makes the pipeline portable.

**QUAST minimum contig length of 500 bp.** A standard threshold that excludes short fragments which inflate contig counts without contributing meaningful sequence.

**HTTPS rather than FTP, with retries.** The ENA serves the same files over both. FTP is throttled or blocked outright on many cloud and institutional networks, and a single transient failure would otherwise abort the whole run. The fetch rule retries five times with a twenty second wait and treats rate-limit and server-error responses as retryable.

**HTTPS rather than FTP, with retries.** The ENA serves the same files over both protocols. FTP is throttled, proxied badly or blocked outright on many cloud and institutional networks, and an FTP fetch that worked locally failed on a CI runner with a server error. The fetch rule now uses HTTPS and retries five times with a twenty second wait, treating rate-limit and server-error responses as retryable rather than fatal.

**Data acquisition inside the workflow.** No FASTQ files are committed. The download is a rule, so data provenance lives in the code rather than in prose, the repository stays under a megabyte, and continuous integration genuinely tests the pipeline from a bare clone rather than from pre-staged files.

## Test data provenance

Accessions were selected from the ENA portal API, filtered to paired-end Illumina genomic runs for taxonomy ID 197 (*Campylobacter jejuni*), then narrowed to runs of between 500,000 and 2,000,000 reads so that depth is adequate but runtime stays short. Three runs from the DRR378 series were chosen. The query is recorded in `docs/ena_query.sh`.

## Known limitations

- QUAST is run without a reference genome, so no misassembly or completeness metrics are reported
- No contamination screening. GC content is used as a crude check, but a tool such as Kraken2 would be needed to detect mixed samples properly
- rRNA operons are collapsed by short-read assembly, so rRNA gene counts underestimate the true number
- No MLST or serotyping
- `--isolate` mode is unsuitable for metagenomic or low-coverage input, so the pipeline is not general-purpose
- Tested only on *C. jejuni* short-read Illumina data
- Full-depth assemblies have not been benchmarked against the subsampled ones

## Requirements

Conda or Mamba, and Snakemake 9. All other software is installed automatically per rule from the pinned environment files in `workflow/envs/`.

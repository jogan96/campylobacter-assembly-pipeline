rule spades:
    input:
        r1="results/trimmed/{sample}_1.fastq.gz",
        r2="results/trimmed/{sample}_2.fastq.gz"
    output:
        contigs="results/assembly/{sample}/contigs.fasta"
    log:
        "logs/spades/{sample}.log"
    params:
        mode=config["spades"]["mode"],
        outdir="results/assembly/{sample}",
        mem=config["spades"].get("memory_gb", 8)
    threads: 4
    conda:
        "../envs/assembly.yaml"
    shell:
        "spades.py {params.mode} -1 {input.r1} -2 {input.r2} "
        "-o {params.outdir} -t {threads} -m {params.mem} > {log} 2>&1"

rule quast:
    input:
        "results/assembly/{sample}/contigs.fasta"
    output:
        "results/quast/{sample}/report.tsv"
    log:
        "logs/quast/{sample}.log"
    params:
        outdir="results/quast/{sample}",
        minlen=config["quast"]["min_contig"]
    threads: 2
    conda:
        "../envs/assembly.yaml"
    shell:
        "quast.py -o {params.outdir} -t {threads} "
        "--min-contig {params.minlen} {input} > {log} 2>&1"

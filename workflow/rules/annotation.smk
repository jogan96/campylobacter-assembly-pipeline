rule prokka:
    input:
        "results/assembly/{sample}/contigs.fasta"
    output:
        gff="results/annotation/{sample}/{sample}.gff",
        txt="results/annotation/{sample}/{sample}.txt"
    log:
        "logs/prokka/{sample}.log"
    params:
        outdir="results/annotation/{sample}",
        genus="Campylobacter",
        species="jejuni",
        mincontig=config["quast"]["min_contig"]
    threads: 4
    conda:
        "../envs/annotation.yaml"
    shell:
        "prokka --outdir {params.outdir} --prefix {wildcards.sample} "
        "--genus {params.genus} --species {params.species} --usegenus "
        "--mincontiglen {params.mincontig} --cpus {threads} --force "
        "{input} > {log} 2>&1"

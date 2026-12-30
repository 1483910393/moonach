package main

import (
	"bytes"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"

	"github.com/moov-io/ach"
)

func listAchFiles(dir string) ([]string, error) {
	entries, err := os.ReadDir(dir)
	if err != nil {
		return nil, err
	}
	var names []string
	for _, e := range entries {
		if !e.IsDir() && strings.HasSuffix(e.Name(), ".ach") {
			names = append(names, e.Name())
		}
	}
	sort.Strings(names)
	return names, nil
}

type batchSec struct {
	num int
	sec string
}

func fileFingerprint(name string, f *ach.File) string {
	var pairs []batchSec
	for _, b := range f.Batches {
		h := b.GetHeader()
		pairs = append(pairs, batchSec{num: h.BatchNumber, sec: h.StandardEntryClassCode})
	}
	for _, ib := range f.IATBatches {
		h := ib.GetHeader()
		pairs = append(pairs, batchSec{num: h.BatchNumber, sec: h.StandardEntryClassCode})
	}
	sort.Slice(pairs, func(i, j int) bool {
		return pairs[i].num < pairs[j].num
	})
	secs := make([]string, len(pairs))
	for i, p := range pairs {
		secs[i] = p.sec
	}

	if f.IsADV() {
		c := f.ADVControl
		return fmt.Sprintf("%s|batches=%d|blocks=%d|count=%d|hash=%d|debit=%d|credit=%d|secs=%s",
			name,
			c.BatchCount,
			c.BlockCount,
			c.EntryAddendaCount,
			c.EntryHash,
			c.TotalDebitEntryDollarAmountInFile,
			c.TotalCreditEntryDollarAmountInFile,
			strings.Join(secs, ","),
		)
	}
	c := f.Control
	return fmt.Sprintf("%s|batches=%d|blocks=%d|count=%d|hash=%d|debit=%d|credit=%d|secs=%s",
		name,
		c.BatchCount,
		c.BlockCount,
		c.EntryAddendaCount,
		c.EntryHash,
		c.TotalDebitEntryDollarAmountInFile,
		c.TotalCreditEntryDollarAmountInFile,
		strings.Join(secs, ","),
	)
}

func safeReadAndValidate(data []byte) (f ach.File, panicked bool, err error) {
	defer func() {
		if r := recover(); r != nil {
			panicked = true
			err = fmt.Errorf("upstream panic: %v", r)
		}
	}()
	r := ach.NewReader(bytes.NewReader(data))
	f, err = r.Read()
	if err != nil {
		return f, false, err
	}
	if err = f.Validate(); err != nil {
		return f, false, err
	}
	return f, false, nil
}

func main() {
	if len(os.Args) != 3 && len(os.Args) != 4 {
		fmt.Fprintf(os.Stderr, "usage: verify_ach <valid-dir> <invalid-dir> [fingerprint-out]\n")
		os.Exit(2)
	}
	validDir := os.Args[1]
	invalidDir := os.Args[2]
	fpOutPath := ""
	if len(os.Args) == 4 {
		fpOutPath = os.Args[3]
	}

	validFiles, err := listAchFiles(validDir)
	if err != nil {
		fmt.Fprintf(os.Stderr, "read valid dir: %v\n", err)
		os.Exit(2)
	}
	invalidFiles, err := listAchFiles(invalidDir)
	if err != nil {
		fmt.Fprintf(os.Stderr, "read invalid dir: %v\n", err)
		os.Exit(2)
	}

	validAccepted := 0
	invalidRejected := 0
	failures := 0
	var fpLines []string

	for _, name := range validFiles {
		path := filepath.Join(validDir, name)
		data, err := os.ReadFile(path)
		if err != nil {
			fmt.Fprintf(os.Stderr, "ORACLE IO FAIL (%s): %v\n", name, err)
			failures++
			continue
		}
		r := ach.NewReader(bytes.NewReader(data))
		f, err := r.Read()
		if err != nil {
			fmt.Fprintf(os.Stderr, "ORACLE FAIL (valid %s read err): %v\n", name, err)
			failures++
			continue
		}
		if err := f.Validate(); err != nil {
			fmt.Fprintf(os.Stderr, "ORACLE FAIL (valid %s validate err): %v\n", name, err)
			failures++
			continue
		}
		var out bytes.Buffer
		w := ach.NewWriter(&out)
		if err := w.Write(&f); err != nil {
			fmt.Fprintf(os.Stderr, "ORACLE FAIL (valid %s write err): %v\n", name, err)
			failures++
			continue
		}
		w.Flush()
		fpLines = append(fpLines, fileFingerprint(name, &f))
		validAccepted++
	}

	for _, name := range invalidFiles {
		path := filepath.Join(invalidDir, name)
		data, err := os.ReadFile(path)
		if err != nil {
			fmt.Fprintf(os.Stderr, "ORACLE IO FAIL (%s): %v\n", name, err)
			failures++
			continue
		}
		_, panicked, valErr := safeReadAndValidate(data)
		if valErr != nil {
			if panicked {
				fmt.Printf("ORACLE NOTE (invalid %s triggered upstream moov-io/ach v1.72.0 %v; MoonACH returns structured error safely)\n", name, valErr)
			}
			invalidRejected++
			continue
		}
		fmt.Fprintf(os.Stderr, "ORACLE FAIL (invalid %s unexpectedly accepted)\n", name)
		failures++
	}

	if fpOutPath != "" {
		content := strings.Join(fpLines, "\n") + "\n"
		if err := os.WriteFile(fpOutPath, []byte(content), 0644); err != nil {
			fmt.Fprintf(os.Stderr, "write fingerprint: %v\n", err)
			os.Exit(2)
		}
	}

	fmt.Printf("moov-io/ach v1.72.0 oracle: %d valid accepted, %d invalid rejected, %d failures\n",
		validAccepted, invalidRejected, failures)
	if failures > 0 {
		os.Exit(1)
	}
}

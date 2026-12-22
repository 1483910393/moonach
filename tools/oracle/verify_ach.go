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

func main() {
	if len(os.Args) != 3 {
		fmt.Fprintf(os.Stderr, "usage: verify_ach <valid-dir> <invalid-dir>\n")
		os.Exit(2)
	}
	validDir := os.Args[1]
	invalidDir := os.Args[2]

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
		r := ach.NewReader(bytes.NewReader(data))
		f, readErr := r.Read()
		if readErr != nil {
			invalidRejected++
			continue
		}
		if valErr := f.Validate(); valErr != nil {
			invalidRejected++
			continue
		}
		fmt.Fprintf(os.Stderr, "ORACLE FAIL (invalid %s unexpectedly accepted)\n", name)
		failures++
	}

	fmt.Printf("moov-io/ach v1.72.0 oracle: %d valid accepted, %d invalid rejected, %d failures\n",
		validAccepted, invalidRejected, failures)
	if failures > 0 {
		os.Exit(1)
	}
}

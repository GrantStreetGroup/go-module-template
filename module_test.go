package mygomodule_test

import (
    "testing"

    "github.com/GrantStreetGroup/my-go-module"
)

func TestVersion(t *testing.T) {
    if mygomodule.Version == "" {
        t.Error("Version should not be empty")
    }
    t.Logf("Module version: %s", mygomodule.Version)
}

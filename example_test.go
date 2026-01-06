package mygomodule_test

import (
    "fmt"

    "github.com/GrantStreetGroup/my-go-module"
)

// ExampleVersion demonstrates how to access the module version.
func ExampleVersion() {
    fmt.Println(mygomodule.Version)
    // Output: 0.1.0
}

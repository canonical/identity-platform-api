// Copyright 2025 Canonical Ltd.
// SPDX-License-Identifier: AGPL-3.0

package main

import (
	"encoding/json"
	"flag"
	"os"
	"strings"

	"github.com/getkin/kin-openapi/openapi2"
	"github.com/getkin/kin-openapi/openapi2conv"
	"github.com/oasdiff/yaml"
)

var (
	srcFile = flag.String("swagger-file", "../openapi/openapi.swagger.json", "Swagger file path")
	dstFile = flag.String("openapiv3-file", "../openapi/openapi.yaml", "destination OpenAPI v3 file path")
	// acceptedOperations lists operation IDs that the server processes
	// asynchronously. Their 200 response is rewritten in the Swagger file to a
	// 202 response with a Location header before the conversion.
	acceptedOperations = flag.String("accepted-operations", "", "comma-separated operation IDs that return 202 Accepted with a Location header")
)

func main() {
	flag.Parse()

	input, err := os.ReadFile(*srcFile)
	if err != nil {
		panic(err)
	}

	if ops := parseOperations(*acceptedOperations); len(ops) > 0 {
		if input, err = normalizeAcceptedResponses(input, ops); err != nil {
			panic(err)
		}
		if err = os.WriteFile(*srcFile, input, 0644); err != nil {
			panic(err)
		}
	}

	var doc2 openapi2.T

	if err = json.Unmarshal(input, &doc2); err != nil {
		panic(err)
	}

	doc3, err := openapi2conv.ToV3(&doc2)
	if err != nil {
		panic(err)
	}

	yml, err := doc3.MarshalYAML()
	if err != nil {
		panic(err)
	}

	output, err := yaml.Marshal(yml)
	if err != nil {
		panic(err)
	}

	if err = os.WriteFile(*dstFile, output, 0644); err != nil {
		panic(err)
	}
}

func parseOperations(list string) map[string]bool {
	ops := map[string]bool{}
	for _, op := range strings.Split(list, ",") {
		if op = strings.TrimSpace(op); op != "" {
			ops[op] = true
		}
	}
	return ops
}

// normalizeAcceptedResponses replaces the 200 response of each listed
// operation with a 202 response that has a Location header.
func normalizeAcceptedResponses(input []byte, ops map[string]bool) ([]byte, error) {
	var doc map[string]any
	if err := json.Unmarshal(input, &doc); err != nil {
		return nil, err
	}

	paths, _ := doc["paths"].(map[string]any)
	for _, rawPath := range paths {
		pathItem, _ := rawPath.(map[string]any)
		for _, rawOperation := range pathItem {
			operation, _ := rawOperation.(map[string]any)
			operationID, _ := operation["operationId"].(string)
			if !ops[operationID] {
				continue
			}

			responses, _ := operation["responses"].(map[string]any)
			if responses == nil {
				responses = map[string]any{}
				operation["responses"] = responses
			}

			response, _ := responses["200"].(map[string]any)
			if response == nil {
				response = map[string]any{}
			}
			delete(responses, "200")

			response["description"] = "Accepted for asynchronous processing."
			response["headers"] = map[string]any{
				"Location": map[string]any{
					"description": "URL of the operation status resource.",
					"type":        "string",
				},
			}
			responses["202"] = response
		}
	}

	return json.MarshalIndent(doc, "", "  ")
}

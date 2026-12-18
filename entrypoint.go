// Copyright 2025 Canonical Ltd.
// SPDX-License-Identifier: AGPL-3.0

package main

import (
	"context"
	"log"
	"net/http"

	"github.com/canonical/identity-platform-api/v0/roles"

	"github.com/grpc-ecosystem/grpc-gateway/v2/runtime"
	"google.golang.org/grpc/grpclog"
	"google.golang.org/protobuf/types/known/emptypb"
)

type roleService struct {
	roles.UnimplementedRolesServiceServer
}

func (r *roleService) ListRoles(ctx context.Context, empty *emptypb.Empty) (*roles.ListRolesResp, error) {
	log.Println("ListRoles")
	return &roles.ListRolesResp{}, nil
}

func (r *roleService) GetRole(ctx context.Context, req *roles.GetRoleReq) (*roles.GetRoleResp, error) {
	log.Println("GetRole")
	return &roles.GetRoleResp{}, nil
}

func (r *roleService) CreateRole(ctx context.Context, req *roles.CreateRoleReq) (*roles.CreateRoleResp, error) {
	log.Println("CreateRole")
	return &roles.CreateRoleResp{}, nil
}

func (r *roleService) UpdateRole(ctx context.Context, req *roles.UpdateRoleReq) (*roles.UpdateRoleResp, error) {
	log.Println("UpdateRole")
	return &roles.UpdateRoleResp{}, nil
}

func (r *roleService) RemoveRole(ctx context.Context, req *roles.RemoveRoleReq) (*roles.RemoveRoleResp, error) {
	log.Println("RemoveRole")
	return &roles.RemoveRoleResp{}, nil
}

func (r *roleService) ListRoleEntitlements(ctx context.Context, req *roles.ListRoleEntitlementsReq) (*roles.ListRoleEntitlementsResp, error) {
	log.Println("ListRoleEntitlements")
	return &roles.ListRoleEntitlementsResp{}, nil
}

func (r *roleService) UpdateRoleEntitlements(ctx context.Context, req *roles.UpdateRoleEntitlementsReq) (*roles.UpdateRoleEntitlementsResp, error) {
	log.Println("UpdateRoleEntitlements")
	return &roles.UpdateRoleEntitlementsResp{}, nil
}

func (r *roleService) RemoveRoleEntitlement(ctx context.Context, req *roles.RemoveRoleEntitlementReq) (*roles.RemoveRoleEntitlementResp, error) {
	log.Println("RemoveRoleEntitlement")
	return &roles.RemoveRoleEntitlementResp{}, nil
}

func (r *roleService) GetRoleGroups(ctx context.Context, req *roles.GetRoleGroupsReq) (*roles.GetRoleGroupsResp, error) {
	log.Println("GetRoleGroups")
	return &roles.GetRoleGroupsResp{}, nil
}

func HTTPHeaderMatcher(key string) (string, bool) {
	switch key {
	case "X-Token-Pagination", "Link":
		return key, true
	default:
		return runtime.DefaultHeaderMatcher(key)
	}
}

func run() error {
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()

	mux := runtime.NewServeMux(runtime.WithIncomingHeaderMatcher(HTTPHeaderMatcher))

	err := roles.RegisterRolesServiceHandlerServer(ctx, mux, new(roleService))
	if err != nil {
		return err
	}

	// Start HTTP server (and proxy calls to gRPC server endpoint)
	return http.ListenAndServe(":8081", mux)
}

func main() {
	if err := run(); err != nil {
		grpclog.Fatal(err)
	}
}

/* verilator lint_off UNUSEDPARAM */
package geometry_pkg;
    `include "geometry_foundations.svh"

    typedef struct packed { // TODO: go ask prof cheng what packed means anyway
        dist_t  x;
        dist_t  y;
    } cart_coord_2d_t;
    typedef struct packed {
        dist_t   x;
        dist_t   y;
        dist_t   z;
    } cart_coord_t;

    localparam  cart_coord_t TOP_LEFT = '{
        x: dist_t'(-320),
        y: dist_t'(-240),
        z: dist_t'(-240)
    };

    function automatic cart_coord_t trunc_add(cart_coord_t a, cart_coord_t b);
        return '{x: DIST_WIDTH'(a.x + b.x), y: DIST_WIDTH'(a.y + b.y), z: DIST_WIDTH'(a.z + b.z) };
    endfunction

    function automatic cart_coord_t trunc_sub(cart_coord_t a, cart_coord_t b);
        return '{x: DIST_WIDTH'(a.x - b.x), y: DIST_WIDTH'(a.y - b.y), z: DIST_WIDTH'(a.z - b.z) };
    endfunction

    function automatic cart_coord_2d_t trunc_add_2d(cart_coord_2d_t a, cart_coord_2d_t b);
        return '{x: DIST_WIDTH'(a.x + b.x), y: DIST_WIDTH'(a.y + b.y)};
    endfunction

    function automatic cart_coord_2d_t trunc_sub_2d(cart_coord_2d_t a, cart_coord_2d_t b);
        return '{x: DIST_WIDTH'(a.x - b.x), y: DIST_WIDTH'(a.y - b.y)};
    endfunction

    // TODO: check wether the bellow function meets timing and consider introducing a dot_t
    function automatic dot_t dot(cart_coord_t a, cart_coord_t b);
        return a.x * b.x + a.y * b.y + a.z * b.z;
    endfunction
    function automatic dist_t udot(cart_coord_t a, cart_coord_t b);
        dot_t dot_product;
        dot_product = a.x * b.x + a.y * b.y + a.z * b.z;
        return dist_t'(dot_product >>> UNIT_SHIFT);
    endfunction

    function automatic det_t det_2d(cart_coord_2d_t a, cart_coord_2d_t b);
        return a.x * b.y - a.y * b.x;
    endfunction
    
    typedef struct packed {
        dist_t  radius;
        angle_t theta;
        angle_t phi;    
    } polar_coord_t;

    function automatic cart_coord_t polar_to_cart(polar_coord_t a);
        return '{
            x: cosp(.angle(a.theta), .distance(sinp( .angle(a.phi), .distance(a.radius)))),
            y: sinp(.angle(a.theta), .distance(sinp( .angle(a.phi), .distance(a.radius)))),
            z: cosp(.angle(a.phi), .distance(a.radius))
        };
    endfunction

    // TODO: experiment and see if these are reasonable values
    localparam angle_t  PADDLE_THETA_OFFSET         = ANGLE_WIDTH'(10);
    localparam angle_t  PADDLE_HALF_THETA_OFFSET    = ANGLE_WIDTH'(PADDLE_THETA_OFFSET >> 1);
    localparam angle_t  PADDLE_PHI_OFFSET           = ANGLE_WIDTH'(10);
    localparam angle_t  PADDLE_HALF_PHI_OFFSET      = ANGLE_WIDTH'(PADDLE_PHI_OFFSET >> 1);
    localparam dist_t   PADDLE_RADIUS_OFFSET        = DIST_WIDTH'(5);
    localparam dist_t   PADDLE_HALF_RADIUS_OFFSET   = DIST_WIDTH'(PADDLE_RADIUS_OFFSET >>> 1);

    typedef struct packed {
        cart_coord_t    center; 
        dist_t          radius; 
    } sphere_t; 
endpackage
